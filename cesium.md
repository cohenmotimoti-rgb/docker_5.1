# Cesium for Omniverse in Isaac Sim 5.1: tutorial pointers

Cesium has no tutorial specific to Isaac Sim. Isaac Sim is built on Omniverse Kit, so the general Cesium for Omniverse tutorials apply.

Tutorial hub: https://cesium.com/learn/omniverse/

## Most relevant tutorials

1. **Quickstart**: https://cesium.com/learn/omniverse/omniverse-quickstart/
   Sign in to Cesium ion (free token), add a globe with terrain and imagery, navigate.
2. **Photorealistic 3D Tiles**: https://cesium.com/learn/omniverse/omniverse-photorealistic-3d-tiles/
   Google's 3D city models, a typical environment for drone flights.
3. **Place objects on the globe**: https://cesium.com/learn/omniverse/omniverse-placing-objects/
   Anchor objects at a latitude/longitude, for example to place a Pegasus drone at a real location.
4. **Add datasets**: https://cesium.com/learn/omniverse/omniverse-datasets/
5. **Add Cesium for Omniverse to Omniverse applications**: https://cesium.com/learn/omniverse/omniverse-adding-cesium-for-omniverse/
   Installs the extension. The image already does this: `start-gui.sh` loads it from `/opt/cesium-exts` and enables it.

## Other tutorials on the hub

- Light the stage: https://cesium.com/learn/omniverse/omniverse-lighting-stage/
- Capture images and video: https://cesium.com/learn/omniverse/omniverse-capturing-images/
- Dynamic skies and sun study: https://cesium.com/learn/omniverse/omniverse-dynamic-skies-sun-study/
- Style by properties: https://cesium.com/learn/omniverse/omniverse-style-by-properties/
- Tileset clipping: https://cesium.com/learn/omniverse/omniverse-tileset-clipping/
- Cesium ion Self-Hosted: https://cesium.com/learn/omniverse/omniverse-self-hosted-ion/

## Running it in this setup

```bash
./run.bash
# inside the container:
./start-gui.sh
```

`start-gui.sh` also sets the renderer options Cesium needs (Fabric Scene Delegate on, `parallelHydraSprimSync`, proxy cubes and geometry streaming off). Without them, Isaac Sim crashed while loading the globe. If Cesium ever shows an "Enable Fabric" dialog, click **Yes**.

The **Cesium** menu appears in Isaac Sim's menu bar. From there, follow the Quickstart. The tutorials show the standard Omniverse app, so menu layouts can look a bit different in Isaac Sim.

Version note: Cesium for Omniverse **v0.27.0** is the release for Kit 107.3 / Isaac Sim 5.1. Versions 0.28 and later are for Isaac Sim 6.x.
