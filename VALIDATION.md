# Validation record

Checked on 27 November 2026 with MATLAB R2025b and the installed FEMM 4.2.

## Analytical sizing

Both original input sets completed and produced the two PlotSizing figures.

| Configuration | Iterations | Air-gap diameter | Active length | Winding factor |
| --- | ---: | ---: | ---: | ---: |
| Inner Rotor | 877 | 117.700 mm | 223.630 mm | 0.965926 |
| Outer Rotor | 317 | 246.827 mm | 40.529 mm | 0.965926 |

## FEMM integration

Each motor was generated from its own sizing results. Automatic periodicity resolved to `t = 4`: a 90-degree anti-periodic sector, with 6 slots and respectively 1 or 7 PM poles. All three tests ran on copies of that generated model. Load was started without pre-existing NoLoad data, exercising the automatic preliminary test.

Smoke-test settings: 5 turns per coil side, 2000 rpm, 12 mechanical steps per electrical period, Load `Id = 0 A pk` / `Iq = 50 A pk`, Curr2Flux `Imax = 100 A pk`, 3 grid points per axis, 0.01 ohm phase resistance, 400 V peak line-to-line limit, maximum speed 1000 rpm. The reduced current grid is for integration testing, not map accuracy.

| Configuration | NoLoad fundamental air-gap flux density | Mean Load torque | Curr2Flux maximum envelope torque |
| --- | ---: | ---: | ---: |
| Inner Rotor | 0.710079 T | 26.1433 Nm | 50.8651 Nm |
| Outer Rotor | 0.788946 T | 11.6242 Nm | 23.0358 Nm |

Both current maps contained six feasible sampled points and produced 101 speed points with finite torque values. All expected figures were created: five NoLoad, two Load and two Curr2Flux.

The Inner Rotor complete-machine reference gave 0.710377 T and 26.1468 Nm. The sector/full mean-torque difference was approximately 0.014%. This is an integration comparison, not a formal convergence study.

Explicit factors `1`, `2` and `4` were accepted for both default machines; incompatible `t = 6` was rejected. Periodic and anti-periodic boundary selection was checked. Actual electromagnetic solves used `t = 4` for both configurations and additionally `t = 1` for the Inner Rotor.

## GUI and source integrity

- The sizing button generated the model and embedded the original geometry and table figures.
- Analysis stayed locked before sizing/model generation and became available afterward.
- The Load button ran a real FEMM test and embedded its torque/current figures.
- All nine original test figures were reconstructed from saved results and successfully embedded, including legends, dual axes and current trajectories.
- All 12 reused original source files matched their GitHub Git-blob SHA-1 hashes byte for byte.
- The GUI, generated messages and documentation are in English.

The outer-rotor extension and runtime adapters are new code. Existing teaching scripts were not edited. The checks above establish software integration with these configurations; they do not establish accuracy for every winding, geometry, current grid or mesh setting.
