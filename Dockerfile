# Isaac Sim 5.1 + Pegasus Simulator (v5.1.0) + PX4 v1.14.3 + Cesium for Omniverse (v0.27.0)
# + ffmpeg and MediaMTX v1.22.1 (RTSP streaming of the drone camera), pyzmq + msgpack (ZMQ streaming)
#
# Build:
#   docker build -t isaac-sim-pegasus:5.1 .
# (override versions with --build-arg PEGASUS_REF=... / PX4_REF=... / CESIUM_URL=...)

FROM nvcr.io/nvidia/isaac-sim:5.1.0

# Pegasus release made for Isaac Sim 5.1.0
ARG PEGASUS_REF=v5.1.0
# PX4 version Pegasus is tested with
ARG PX4_REF=v1.14.3
# Cesium for Omniverse v0.27.0 (Kit 107 / Isaac Sim 5.1) Linux zip
ARG CESIUM_URL=https://github.com/CesiumGS/cesium-omniverse/releases/download/v0.27.0/CesiumGS-cesium-omniverse-linux-x86_64-v0.27.0.zip

USER root
ENV DEBIAN_FRONTEND=noninteractive \
    PIP_BREAK_SYSTEM_PACKAGES=1

# ---------------------------------------------------------------- system deps
RUN apt-get update && apt-get install -y --no-install-recommends \
        git make cmake ninja-build build-essential \
        python3 python3-pip python3-dev \
        libxml2-utils zip unzip wget ca-certificates lsb-release \
    && rm -rf /var/lib/apt/lists/*

# ---------------------------------------------------------------- PX4 SITL
# empy must stay < 4 for PX4 1.14.x
RUN pip3 install --no-cache-dir \
        kconfiglib jinja2 "empy==3.3.4" jsonschema pyros-genmsg \
        packaging toml numpy future pyyaml setuptools

# clone in its own layer so a failed build doesn't re-download everything
RUN git clone https://github.com/PX4/PX4-Autopilot.git /opt/PX4-Autopilot \
    && cd /opt/PX4-Autopilot \
    && git checkout ${PX4_REF} \
    && git submodule update --init --recursive

# PX4 1.14.x doesn't compile with GCC 13 (Ubuntu 24.04 default): missing <cstdint>
# includes + -Werror. Build it with GCC 12 instead.
RUN apt-get update && apt-get install -y --no-install-recommends gcc-12 g++-12 \
    && rm -rf /var/lib/apt/lists/*

RUN cd /opt/PX4-Autopilot \
    && CC=gcc-12 CXX=g++-12 make px4_sitl_default \
    && chown -R 1234:1234 /opt/PX4-Autopilot

# ---------------------------------------------------------------- Pegasus
# Pegasus' setup.py needs ISAACSIM_PATH (it registers a dependency in
# $ISAACSIM_PATH/apps/isaacsim.exp.base.kit)
ENV ISAACSIM_PATH=/isaac-sim \
    ISAACSIM_PYTHON=/isaac-sim/python.sh \
    ISAACSIM=/isaac-sim/isaac-sim.sh

RUN git clone --branch ${PEGASUS_REF} --depth 1 \
        https://github.com/PegasusSimulator/PegasusSimulator.git /opt/PegasusSimulator \
    && /isaac-sim/python.sh -m pip install --no-cache-dir \
        --editable /opt/PegasusSimulator/extensions/pegasus.simulator \
    # point Pegasus at the PX4 build inside the image
    && for f in $(find /opt/PegasusSimulator/extensions -name 'config*.yaml'); do \
         sed -i "s|^\(\s*px4_dir:\).*|\1 /opt/PX4-Autopilot|" "$f"; \
       done \
    # Patch Pegasus's on_load_vehicle:
    #   1. Add an auto-init guard so you can File > Open any USD (including Cesium
    #      scenes that can't be referenced) and then click Load Vehicle — no
    #      Pegasus Load Scene required. Also fixes the stale-World _scene teardown
    #      from stage switches.
    #   2. Fix the vanilla physics-context check: it uses `hasattr`, but
    #      SimulationContext.__init__ already sets _physics_context = None, so
    #      hasattr always passes and initialize_simulation_context_async never
    #      fires through our File > Open path. Use `getattr(..., None) is None`.
    # See plan.md §5.
    && python3 -c "import pathlib; \
p = pathlib.Path('/opt/PegasusSimulator/extensions/pegasus.simulator/pegasus/simulator/ui/ui_delegate.py'); \
s = p.read_text(); \
marker = '            # Check if we already have a physics environment activated. If not, then activate it\n'; \
guard = '            # (Local patch) If no World exists yet (user opened the stage via File > Open),\n            # or a stage switch invalidated the current one (deleted _scene),\n            # (re)initialize the World on the current stage before spawning the vehicle.\n            if self._pegasus_sim.world is None or not hasattr(self._pegasus_sim.world, \"_scene\"):\n                self._pegasus_sim.initialize_world()\n'; \
old_check = 'if hasattr(self._pegasus_sim.world, \"_physics_context\") == False:'; \
new_check = 'if getattr(self._pegasus_sim.world, \"_physics_context\", None) is None:  # (Local patch) hasattr alone is wrong: __init__ sets _physics_context=None'; \
assert marker in s; \
assert old_check in s; \
s = s.replace(marker, guard + marker, 1); \
s = s.replace(old_check, new_check, 1); \
p.write_text(s)" \
    && chown -R 1234:1234 /opt/PegasusSimulator

# ---------------------------------------------------------------- Cesium
RUN mkdir -p /opt/cesium \
    && wget -q -O /tmp/cesium.zip "${CESIUM_URL}" \
    && unzip -q /tmp/cesium.zip -d /opt/cesium \
    && rm /tmp/cesium.zip \
    # expose the folder that contains cesium.omniverse/ and cesium.usd.plugins/
    && EXT_DIR="$(dirname "$(find /opt/cesium -type d -name 'cesium.omniverse*' | head -n1)")" \
    && test -d "${EXT_DIR}" \
    && ln -s "${EXT_DIR}" /opt/cesium-exts \
    && chown -R 1234:1234 /opt/cesium

# ---------------------------------------------------------------- RTSP streaming
# ffmpeg encodes the drone camera; MediaMTX is the RTSP server fly_drone.py
# starts when --stream_url points at this machine.
# (ARG declared here, not at the top: an ARG invalidates the cache of every RUN after it.)
ARG MEDIAMTX_URL=https://github.com/bluenviron/mediamtx/releases/download/v1.22.1/mediamtx_v1.22.1_linux_amd64.tar.gz
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /opt/mediamtx \
    && wget -q -O /tmp/mediamtx.tgz "${MEDIAMTX_URL}" \
    && tar -xzf /tmp/mediamtx.tgz -C /opt/mediamtx mediamtx mediamtx.yml LICENSE \
    && rm /tmp/mediamtx.tgz

# ZMQ streaming of the drone camera (fly_drone.py --stream_url zmq:tcp://...)
RUN /isaac-sim/python.sh -m pip install --no-cache-dir "pyzmq==26.2.0" "msgpack==1.1.0"

# Extra Kit extensions from NVIDIA's registry, copied from exts/ so they work
# offline and on every computer: omni.kit.window.environment = Environments window
# (sky/lighting presets). To add another one: enable it in Window > Extensions,
# copy its folder from docker/isaac-sim/data/exts/v2/ into exts/, add --enable below.
COPY --chown=1234:1234 exts/ /opt/kit-exts/

# Shortcuts in /isaac-sim (the container's home and start folder) to the scripts in
# the mounted ~/ov: `./python.sh fly_drone.py ...`, `./stop_drone.sh` and `./start_paris.bash`. They
# dangle until ~/ov is mounted at /isaac-sim/ov (run.bash does that).
RUN ln -sfn /isaac-sim/ov/fly_drone.py /isaac-sim/fly_drone.py \
    && ln -sfn /isaac-sim/ov/stop_drone.sh /isaac-sim/stop_drone.sh \
    && ln -sfn /isaac-sim/ov/start_paris.bash /isaac-sim/start_paris.bash \
    && chown -h 1234:1234 /isaac-sim/fly_drone.py /isaac-sim/stop_drone.sh /isaac-sim/start_paris.bash

# ---------------------------------------------------------------- launcher
# The --/... settings are what Cesium needs (see plan.md §5, Cesium crash).
# Keep this launcher the same as the one in Dockerfile.launcher-patch.
# Launches the GUI with Pegasus + Cesium enabled (written here so the build
# doesn't depend on extra files next to the Dockerfile)
RUN printf '%s\n' \
        '#!/usr/bin/env bash' \
        'exec /isaac-sim/runapp.sh \' \
        '    --ext-folder /opt/PegasusSimulator/extensions \' \
        '    --ext-folder /opt/cesium-exts \' \
        '    --ext-folder /opt/kit-exts \' \
        '    --enable pegasus.simulator \' \
        '    --enable cesium.omniverse \' \
        '    --enable omni.kit.window.environment \' \
        '    --/app/useFabricSceneDelegate=true \' \
        '    --/app/usdrt/scene_delegate/enableProxyCubes=false \' \
        '    --/app/usdrt/scene_delegate/geometryStreaming/enabled=false \' \
        '    --/omnihydra/parallelHydraSprimSync=false \' \
        '    "$@"' \
        > /isaac-sim/start-gui.sh \
    && chmod +x /isaac-sim/start-gui.sh \
    && chown 1234:1234 /isaac-sim/start-gui.sh

USER 1234:1234
WORKDIR /isaac-sim