# Quick start: fly a PX4 drone over San Francisco or Paris

Isaac Sim 5.1 + Pegasus + PX4 + Cesium, in Docker, flown with QGroundControl.
Full details and troubleshooting: [plan.md](plan.md).

<!-- toc -->
**Contents**

- [0. Once: get the image](#0-once-get-the-image)
- [1. Start the container](#1-start-the-container)
- [2. Start QGroundControl (on the host)](#2-start-qgroundcontrol-on-the-host)
- [3. Fly over San Francisco](#3-fly-over-san-francisco)
- [4. Fly over Paris](#4-fly-over-paris)
- [5. Take off](#5-take-off)
- [6. Optional: stream the drone camera](#6-optional-stream-the-drone-camera)
  - [6a. RTSP](#6a-rtsp)
  - [6b. ZMQ](#6b-zmq)
  - [6c. Headless (no Isaac Sim window)](#6c-headless-no-isaac-sim-window)
  - [6d. Globe coordinates instead of stage meters](#6d-globe-coordinates-instead-of-stage-meters)
- [7. MAVLink Console commands (QGroundControl)](#7-mavlink-console-commands-qgroundcontrol)
- [8. Stop](#8-stop)
- [If something is wrong](#if-something-is-wrong)
<!-- /toc -->

## 0. Once: get the image

Either build it (slow: downloads Isaac Sim and compiles PX4):

```bash
cd ~/docker_5.1
./build.sh
```

or load the image built on another computer, keep the previous one as a fallback, and add the Cesium settings and the extra extensions in `exts/` to it (a few seconds after the load):

```bash
cd ~/docker_5.1
docker tag isaac-sim-pegasus:5.1 isaac-sim-pegasus-previous:5.1   # fallback
docker load < isaac-sim-pegasus.tar.gz                             # replaces the isaac-sim-pegasus:5.1 tag
docker tag isaac-sim-pegasus:5.1 isaac-sim-pegasus-loaded:5.1
docker build -t isaac-sim-pegasus:5.1 --build-arg BASE=isaac-sim-pegasus-loaded:5.1 -f Dockerfile.launcher-patch .
```

To go back: `docker tag isaac-sim-pegasus-previous:5.1 isaac-sim-pegasus:5.1`. Details in [plan.md §2](plan.md).

The host setup (folders, permissions, NVIDIA CDI spec) is in [plan.md §1](plan.md).

## 1. Start the container

```bash
cd ~/docker_5.1
./run.bash
```

You get a shell inside the container, in `/isaac-sim`. Your host folder `~/ov` is `/isaac-sim/ov` there. It holds the scenes and the scripts `fly_drone.py` and `camera_stream.py`.

`/isaac-sim/fly_drone.py`, `/isaac-sim/stop_drone.sh` and `/isaac-sim/start_paris.bash` are links to the scripts in `~/ov` (built into the image), so from the start folder these short forms work too:

```bash
./python.sh fly_drone.py --usd /isaac-sim/ov/paris.usd    # same as /isaac-sim/python.sh /isaac-sim/ov/fly_drone.py ...
./stop_drone.sh
./start_paris.bash                                                # Paris, headless, RTSP (section 4)
```

## 2. Start QGroundControl (on the host)

```bash
~/docker_5.1/QGroundControl-x86_64.AppImage
```

It connects to PX4 by itself on UDP 14550 once the drone is spawned.

## 3. Fly over San Francisco

Inside the container:

```bash
# suggested: no Isaac Sim window; watch the drone camera in QGroundControl (video setup: section 6a)
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/sanfrancisco.usd --pos 0 0 -15 --yaw 0 \
    --cam_rpy 0 90 0 --stream_url rtsp://localhost:8554/camera_stream --headless

# with the Isaac Sim window
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/sanfrancisco.usd --pos 0 0 -15 --yaw 0
```

- The ground at the San Francisco origin is at Z = -15. The same spot as a globe position: `--geo 37.7749 -122.4194 -15`.
- `--usd` and `--pos` are optional here: `sanfrancisco.usd` is the default scene and `0 0 -15` the default position.

## 4. Fly over Paris

Inside the container:

```bash
# suggested: no Isaac Sim window; watch the drone camera in QGroundControl (video setup: section 6a)
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd \
    --cam_rpy 0 90 0 --stream_url rtsp://localhost:8554/camera_stream --headless

# with the Isaac Sim window
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd

# with the Environments-window sky (needs internet for the sky too)
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris-dynamic.usd \
    --cam_rpy 0 90 0 --stream_url rtsp://localhost:8554/camera_stream --headless

# start somewhere else: latitude, longitude, height above the WGS84 ellipsoid (street level is ~79)
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd --geo 48.856961 2.351283 81
```

- **Shortcuts** for the `paris-dynamic.usd` command above (extra `fly_drone.py` options can be added, e.g. `--stream_res 640x360 --stream_fps 15`; Ctrl-C stops the flight):
  - in the container, from `/isaac-sim` where `./run.bash` lands you: `./start_paris.bash`;
  - on the host: `~/docker_5.1/paris.bash`. If the container isn't running, it starts it and flies (the container exits with the flight); if it is running, it flies in it.
- Paris's georeference origin is 48.8566, 2.3522 at a height of 133.6 m. Stage Z is relative to that, so the ground is around Z = -55, not -15.
- With `--geo`, the height is above the WGS84 ellipsoid: the ground there is around **79–85**. Don't use -15: the drone spawns about 95 m underground and falls.
- The drone starts at **Place de la Concorde** (48.86579489277297, 2.321659232207413, 2 m above the street) in `paris.usd`, `paris-dynamic.usd` and `paris-dark.usd`: each scene has an empty Xform at `/World/quadrotor` there, and `fly_drone.py` starts the drone at it. So `--usd /isaac-sim/ov/paris.usd` alone is enough, and `--pos` / `--geo` still override it. To move the default, move that prim in the GUI and save. The scenes before this change (start near the Hôtel de Ville) are in `~/ov/old/before-concorde-start-2026-12-13/`.
- What each scene contains: [scenes.md](scenes.md).
- Paris uses Google Photorealistic 3D Tiles through Cesium ion. It needs a valid Cesium ion token in the scene and network access.
- Not verified yet: whether those Google tiles have collision. If the drone falls through the ground at the right height, that's the cause.

## 5. Take off

In QGroundControl, open **Analyze Tools → MAVLink Console**:

```
param set MIS_TAKEOFF_ALT 100
commander takeoff
```

- Wait for `Ready for takeoff!` in the Isaac Sim terminal first.
- If arming fails with a battery error: `param set CBRK_SUPPLY_CHK 894281`.
- To change altitude in flight: click the drone → **Change Altitude**.
- The value resets with every new container (`run.bash` uses `--rm`).

## 6. Optional: stream the drone camera

Options you can add to any `fly_drone.py` command:

| Option | Meaning | Default |
|---|---|---|
| `--cam_rpy ROLL PITCH YAW` | Camera angles in degrees, relative to the drone. `0 90 0` looks straight down, `0 45 0` looks forward and down. | `0 0 0` (straight ahead) |
| `--stream_url URL` | Where to send the camera: `rtsp://...` or `zmq:tcp://...` | no stream |
| `--stream_res WxH` | Camera resolution. | `1280x720` |
| `--stream_fps N` | Frame rate. | `30` |
| `--yaw DEG` | Drone heading at spawn. | `0` |
| `--headless` | No Isaac Sim window. The stream still works. | off |
| `--no_realtime` | Run as fast as the machine allows (shows the headroom), see 6c. | off |

### 6a. RTSP

**Isaac Sim, San Francisco** (in the container):

```bash
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/sanfrancisco.usd --pos 0 0 -15 \
    --cam_rpy 0 90 0 --stream_url rtsp://localhost:8554/camera_stream
```

**Isaac Sim, Paris** (in the container):

```bash
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd \
    --cam_rpy 0 90 0 --stream_url rtsp://localhost:8554/camera_stream
```

The script starts the RTSP server (MediaMTX) by itself on port 8554.

**Watching on the host:** pick one.

ffplay, low latency (recommended):

```bash
ffplay -rtsp_transport tcp -fflags nobuffer -flags low_delay -framedrop rtsp://localhost:8554/camera_stream
```

ffplay, plain:

```bash
ffplay -rtsp_transport tcp rtsp://localhost:8554/camera_stream
```

VLC (buffers about 1 s by default; `--network-caching` lowers that):

```bash
vlc --network-caching=100 rtsp://localhost:8554/camera_stream
```

QGroundControl: **Application Settings → Video → Source: RTSP Video Stream**, then set the URL to `rtsp://localhost:8554/camera_stream`. The camera shows in the Fly view.

To watch from another machine, replace `localhost` with this host's name or IP.

### 6b. ZMQ

Start the receiver first. It **binds**, and Isaac Sim **connects** to it, like `isaacsim.zmq.bridge`.

**1. Receiver on the host.** One-time install in a Python virtual environment. Ubuntu 24.04's own Python has no `pip` and refuses packages installed into it, so the viewer gets its own venv in `~/venvs/zmq`:

```bash
sudo apt install python3-venv                                    # once: lets python3 create venvs
python3 -m venv ~/venvs/zmq
~/venvs/zmq/bin/pip install pyzmq msgpack numpy opencv-python
```

No need to activate it: running `~/venvs/zmq/bin/python` uses the venv directly.

Save as `~/ov/zmq_view.py`:

```python
import sys, zmq, msgpack, numpy as np, cv2

fmt = sys.argv[1] if len(sys.argv) > 1 else "raw"   # raw or jpeg
w, h = 1280, 720                                     # must match --stream_res for raw

sock = zmq.Context().socket(zmq.SUB)
sock.bind("tcp://*:5561")
sock.setsockopt(zmq.SUBSCRIBE, b"camera/image")
while True:
    topic, payload = sock.recv_multipart()
    data = msgpack.unpackb(payload)
    if fmt == "jpeg":
        img = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
    else:
        img = np.frombuffer(data, np.uint8).reshape(h, w, 3)   # BGR
    cv2.imshow("drone", img)
    if cv2.waitKey(1) == 27:   # Esc quits
        break
```

Run it:

```bash
~/venvs/zmq/bin/python ~/ov/zmq_view.py          # raw
~/venvs/zmq/bin/python ~/ov/zmq_view.py jpeg     # jpeg
```

**2. Isaac Sim** (in the container). Raw BGR is the default and fastest on the same machine:

```bash
# San Francisco
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/sanfrancisco.usd --pos 0 0 -15 \
    --cam_rpy 0 90 0 --stream_url zmq:tcp://localhost:5561

# Paris
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd \
    --cam_rpy 0 90 0 --stream_url zmq:tcp://localhost:5561
```

JPEG is better across a network. Replace `localhost` with the receiver's IP:

```bash
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd \
    --cam_rpy 0 90 0 --stream_url "zmq:tcp://localhost:5561?format=jpeg&quality=80"
```

URL options: `format=raw|jpeg`, `topic=...` (default `camera/image`), `quality=1..100` (default 80, JPEG only). Keep the quotes when the URL contains `&`.

### 6c. Headless (no Isaac Sim window)

The suggested commands in sections 3 and 4 run headless: `--headless` starts no Isaac Sim window, and `--stream_url` is how you see the drone camera (in QGroundControl, `ffplay` or VLC, section 6a). Leave `--headless` out to get the Isaac Sim window back, for example to look around the scene or change it in the GUI.

Headless without `--stream_url` also works, but then the only view is QGroundControl's map.

With `--headless` and `--stream_url` together, Isaac Sim also stops rendering its hidden viewport, and Cesium loads tiles only for the drone camera. Nobody can see the viewport there, so this saves rendering and tile work.

With `--stream_url` (window or not), Isaac Sim renders only as often as the stream needs: `--stream_fps` times per simulated second instead of Pegasus's default 60. Physics stays at 250 Hz, which is what PX4 expects. At start it prints `[fly_drone] physics 250 Hz, rendering 30 Hz`.

**Real time.** `fly_drone.py` holds the simulation to real time: when it's ahead of the clock it waits, so PX4 and QGroundControl see the drone move at real speed. If the machine can't keep up, the simulation runs slower than real time. It doesn't try to catch up by rushing once it is more than 0.5 s behind. `--no_realtime` turns the limit off, so it runs as fast as the machine allows.

Every 10 s it prints how well it keeps up:

```
[fly_drone] real-time 1.00x, stream 30.0 fps
```

That's what Paris gives headless at 1280x720 / 30 fps on this computer (tested 2026-12-16). With `--no_realtime` it reaches about 1.3x, which is the headroom left for more drones.

Around 1.00x is real time. Clearly below 1, for example 0.65x, means the computer is too slow for this scene and settings: the drone flies in slow motion and the stream gets fewer frames per second than `--stream_fps`. (`--stream_fps` counts frames per simulated second, so at 0.65x a 30 fps stream arrives at about 20 fps.) On a laptop, `powerprofilesctl set performance` helps (back with `powerprofilesctl set balanced`).

`fly_drone.py` also runs Pegasus's per-physics-step vehicle code in a faster form (`~/ov/pegasus_speedup.py`: same results, without a slow USD read and repeated lookups, 250 times per second for each drone). At start it prints `[pegasus_speedup] active`, and after 100 steps `self-check passed`. If the self-check ever fails, it switches back to the original Pegasus code by itself and logs an error. `--no_pegasus_patch` turns it off, to compare the `real-time` numbers.

Two more speed-ups, found with Kit's CPU profiler: Kit's own frame-rate limiter is off (it slept after quick frames and capped the simulation at about 0.92x; `fly_drone.py` keeps real time itself), and Python's garbage collector skips the objects created at start-up (`gc.freeze()`: it took about 10% of the time, with pauses of up to 0.27 s). At start it prints `[fly_drone] garbage collector: … start-up objects frozen`. To compare: `--kit_rate_limit` and `--no_gc_freeze`.

What a good headless start looks like (between Isaac Sim's own messages; the first run in a new container can take a couple of minutes):

```
[pegasus_speedup] active: ...
[fly_drone] physics 250 Hz, rendering 30 Hz
[fly_drone] headless + stream: viewport not rendered, Cesium loads tiles for the drone camera only
[fly_drone] garbage collector: ... start-up objects frozen
[pegasus_speedup] /World/quadrotor: self-check passed (100 steps)
[fly_drone] real-time 1.00x, stream 30.0 fps
```

Full log of each run, on the host: `~/docker_5.1/docker/isaac-sim/kit-logs/Kit/Isaac-Sim Full/5.1/`. Profiling: [plan.md, Real time and performance](plan.md#real-time-and-performance).

### 6d. Globe coordinates instead of stage meters

`--geo LAT LON HEIGHT` replaces `--pos`. Don't use both. HEIGHT is above the WGS84 ellipsoid.

```bash
# San Francisco origin, on the ground
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/sanfrancisco.usd --geo 37.7749 -122.4194 -15

# Paris origin, on the ground (about 79-85 m above the ellipsoid)
/isaac-sim/python.sh /isaac-sim/ov/fly_drone.py --usd /isaac-sim/ov/paris.usd --geo 48.8566 2.3522 80
```

## 7. MAVLink Console commands (QGroundControl)

| Command | What it does |
|---|---|
| `param set MIS_TAKEOFF_ALT 100` | Takeoff altitude: 100 m above the takeoff point. |
| `commander takeoff` | Arm and take off. |
| `commander land` | Land. |
| `param set CBRK_SUPPLY_CHK 894281` | Skip the battery check if arming fails with a battery error. |
| `listener vehicle_global_position` | Current latitude, longitude and altitude. The altitude is on the same scale as `--geo` HEIGHT. |
| `listener vehicle_local_position` | Position in meters from home (North/East/Down). |
| `listener vehicle_gps_position` | Raw simulated GPS. |

## 8. Stop

Close the Isaac Sim window, or press Ctrl-C. PX4, and the stream server if one was started, stop with it.

If a run crashed or was killed, PX4, MediaMTX or ffmpeg can stay behind, and the next run's PX4 can't start (QGroundControl shows the drone as disconnected). Stop everything that `fly_drone.py` runs, from inside the container or from the host:

```bash
/isaac-sim/ov/stop_drone.sh      # inside the container (or ./stop_drone.sh from /isaac-sim)
~/ov/stop_drone.sh               # on the host
~/ov/stop_drone.sh -n            # dry run: only list what would be stopped
```

Leaving the container (`exit`) also stops everything.

## If something is wrong

| Symptom | Fix |
|---|---|
| Script stops with a DNS / "cannot resolve" error, or the map is empty | The network wasn't ready, and Cesium doesn't retry. Check the network and run it again. |
| Drone falls, no city visible | The spawn height is wrong for the scene. See the heights in sections 3 and 4. |
| QGroundControl says "Not Ready" | Click the red banner and read **Overall Status**. A battery error needs `CBRK_SUPPLY_CHK`, see section 5. |
| QGroundControl shows the drone as disconnected; `ps` shows `[px4] <defunct>` | A PX4 from an earlier run is still running. Stop `fly_drone.py`, run `/isaac-sim/ov/stop_drone.sh`, start again. |
| QGroundControl logs `Geolocation disabled for UID 1000` | Harmless: QGroundControl asks for this computer's own location and Location Services are off. The drone's position comes from PX4. |
| Permission denied on a file in `~/ov` (on the host or in Isaac Sim) | On the host, run `~/docker_5.1/fix_perms.sh`. If the container was started before 2026-12-13, exit and start it again with `./run.bash` (it now sets `umask 0002`). |
| `[fly_drone] real-time` clearly below 1.00x | Check you used `--headless` with `--stream_url` and that the start lines of 6c appear. Lower `--stream_res` or `--stream_fps`, close other heavy programs. More in plan.md §5. |
| PX4 prints `poll timeout` errors at start | Normal while the scene loads. Only a problem if they continue during flight. |
| `[Error] ROS2 Bridge startup failed` | Harmless: there's no ROS 2 in this image. |
| Stream is laggy | Use the `ffplay` flags above. VLC buffers by default. |
