# Night lighting on stock JA2 maps

These are matched crops from the tactical renderer at 22:00, with ambient shade 12 and Improved Lighting enabled. Each pair compares [upstream 8adf9bd](https://github.com/1dot13/source/commit/8adf9bd5730d8235bdd85facb29131801cb3e31c) with the three changes running together. The game used the same map data, camera and light placement on both sides. The crops have their original pixel colors and resolution.

For each pair the capture harness loaded the sector and placed a single `LIGHT6` source in memory. Other map lights were off for these four comparisons. Furniture, walls, stones and fences are all original map objects. The two interior views hide the roofs. In Omerta the engine's wall reveal makes the dresser visible. The wall still blocks light. Lower shade numbers mean brighter light.

| Scene | Before | All three changes |
|---|---|---|
| A9 · dresser | ![Before, dresser lit through wall](omerta-junction-before.png) | ![After, dresser stays dark](omerta-junction-after.png) |
| K4 · wire | ![Before, wire fence](wire-fence-before.png) | ![After, lighter grass behind wire](wire-fence-after.png) |
| D13 · rocks | ![Before, rock outcrop](rock-outcrop-before.png) | ![After, darker ground behind rock](rock-outcrop-after.png) |
| P3 · piano room | ![Before, flat wall sections](piano-room-before.png) | ![After, interpolated wall sections](piano-room-after.png) |

| Sector | Object grid | Source grid | Observation |
|---|---:|---:|---|
| A9 | 13339 | 13340 | The dresser went from 2 to 12. The visible wall stayed at 2 and the floor at 12. |
| K4 | 12248 | 12249 | The first ground tile beyond the fence went from 6 to 4. |
| D13 | 11747 | 11907 | The first ground tile beyond the rock went from 7 to 12. |
| P3 | 11743 | 11903 | The wall kept its center shade of 3. The transition across adjacent sections softened within the existing palette. |

## Compatibility

The combined Windows x86 Release build included [#852 at fb33c70](https://github.com/1dot13/source/pull/852), [soft blockers at 6ae048f](https://github.com/Brian-Otten/source/commit/6ae048f3aebb870c0046805856cd836f6dadbfc4) for [#714](https://github.com/1dot13/source/issues/714) and [wall shading at 135ff33](https://github.com/Brian-Otten/source/commit/135ff330ef4a9d35dcbda176cbbe87cb4c1f59d4) for [#715](https://github.com/1dot13/source/issues/715). The Git tree for the tested combination was `e3e908b166f31ebd7caac5800f9ea0e426ca493e`. JA2 and JA2UB each passed 353 focused checks. Captures used JA2 with a diagnostic startup hook linked to the same lighting and renderer objects as the release build.

The final run compared 25 views across nine sectors. All 19 single-source tests restored the original frame exactly after removing the lamp. The other views included four with only existing map lights and two with an added lamp overlapping existing lights. In those two overlap tests, direct removal left residual shading in both builds. A full `LightSpriteRenderAll()` refresh restored those frames exactly. No campaign or performance benchmark was run.
