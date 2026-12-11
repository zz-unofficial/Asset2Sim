<div align="center">

# Asset2Sim

**面向物理交互的原生三维资产：资产生成、局部编辑与机器人仿真验证**

[项目网站](https://zz-unofficial.github.io/Asset2Sim/zh/) · [研究报告](report/report.pdf) · [实验文档](docs/README.md)

<img src="report/assets/figures/project-overview.png" alt="从左到右为碗的输入图、带纹理重建网格、接触实验所用的 CoACD 碰撞组件和 LIBERO-Goal 抓取画面。" width="960">

</div>

## 项目介绍

> 西北工业大学 机器视觉与人工智能 课程项目

Asset2Sim 研究如何把单图生成的三维资产用于机器人仿真。我们对比了不同模型生成的几何、PBR 外观与网格拓扑，开展了点云编辑和解码前体素修复，并在 MuJoCo 和 LIBERO-Goal 中验证了碰撞表示与物性参数对机器人操作的影响。

| 研究方向 | 实验内容 |
| --- | --- |
| **单图重建评测** | 对比 SF3D、SPAR3D 和 TRELLIS.2。在 GSO 的 32 个对象上评测几何与外观，在 ABO 的 6 个对象上比较 PBR 渲染，并用程序化样例检验孔洞和薄壁结构。 |
| **局部编辑与物理适配** | 编辑 SPAR3D 的中间点云，重建圆环碰撞体，比较缩孔前后的探针接触。 |
| **结构诊断与修复** | 复现 PhysX-Omni 的刚体、铰接和柔性资产。用独立重建结果定位解码前的杯口封盖与多余部件，在修复后检查网格和接触结果。 |
| **机器人仿真验证** | 在 MuJoCo 中测试抓取、推动和关节操作，并用冻结的 Cosmos Policy 开展 LIBERO-Goal 零样本资产迁移。 |

## 实验结果总览

| 实验 | 主要结果 |
| --- | --- |
| GSO 单图重建（32 个对象） | TRELLIS.2 的生成 Chamfer-L1 中位数为 **0.01542**，F-score@2% 为 **72.13%**，两项均居三模型首位。 |
| ABO 材质评测（6 个对象） | 固定光照下，TRELLIS.2 的 PBR LPIPS 中位数为 **0.07439**，SF3D 和 SPAR3D 分别为 0.14485 和 0.15473。 |
| 碰撞分解 | 对标准圆环，CoACD（阈值 0.10）将静态接触误报率从 **10.29%** 降至 **2.09%**，动态探针结果与参考的一致次数从 **9/24** 增至 **24/24**。 |
| 刚体物性对照 | 在相同密度先验和推动条件下，参考盒、SF3D 与 SPAR3D 重建盒的质量分别为 **1.800、0.922、0.656 kg**，推动位移分别为 **1.58、2.52、3.33 cm**。 |
| SPAR3D 局部编辑 | 重建圆环的孔径由 **49.05 mm** 缩至 **39.26 mm**。编辑前探针 3 次均通过，编辑后 3 次均受阻。 |
| PhysX-Omni 复现与结构修复 | 在 12 个刚体、铰接与柔性案例上检查类别、部件和导出结构。马克杯去除体素封盖并重新解码后，在逐部件 CoACD 条件下，探针进入深度从 **0 mm** 增至 **181 mm**。 |
| MuJoCo 固定轨迹抓取 | UR5e 抓取参考盒与 SF3D 重建盒均成功 **3/3** 次，SPAR3D 重建盒为 **0/3**。 |
| LIBERO-Goal 零样本迁移 | 对同一个生成碗，单凸包、CoACD 加旧惯量、CoACD 加薄壳惯量三种条件的成功次数依次为 **0/30、11/30、25/30**。 |

完整指标和逐例结果见 [项目网站](https://zz-unofficial.github.io/Asset2Sim/zh/) 与 [研究报告](report/report.pdf)。

## 快速开始

```bash
git clone --recurse-submodules https://github.com/zz-unofficial/Asset2Sim.git
cd Asset2Sim
```

### 单图生成

安装 SF3D 环境并准备权重后，用仓库自带的参考盒图像生成一个 GLB。 [环境与权重准备](docs/protocols/model_reproduction.md#sf3d-环境与生成)

```bash
conda activate asset2sim-sf3d
asset2sim run --config configs/experiments/sf3d_debug.yaml \
  --sample-id debug_box_v0 --output data/generated/sf3d/debug/run01
```

### 机械臂仿真

在 Linux X11 桌面运行。首次运行时安装物理环境和机器人模型，再导入上一步的 GLB。 [交互说明](docs/protocols/robot_grasp.md#从图片或-glb-进入交互)

```bash
bash scripts/setup_physics.sh
bash scripts/setup_menagerie.sh
conda activate asset2sim-physics
asset2sim asset-interactive \
  --mesh data/generated/sf3d/debug/run01/debug_box_v0/mesh.glb \
  --run data/generated/sf3d/debug/run01 --extent 0.10 \
  --output results/physics/assets/box_run01
```

## 工程架构

```text
Asset2Sim/
├── src/asset2sim/         # Python 实验代码
│   ├── generation/       # 预训练模型适配与点云编辑
│   ├── experiments/      # 批量推理、PhysX-Omni 与体素修复
│   ├── evaluation/       # 几何、材质与拓扑评测
│   ├── geometry/         # 网格清理与坐标变换
│   ├── collision/        # 单凸包与 CoACD 凸分解
│   └── simulation/       # 接触试验、刚体动力学与机械臂控制
├── configs/              # 模型、评测与仿真配置
├── data/manifests/        # 各模型使用的输入清单
├── experiments/datasets/ # 评测对象与数据来源
├── environments/         # 各模型与仿真的 Conda 环境
├── scripts/              # 安装与复现入口
├── third_party/          # 上游代码子模块
├── docs/                 # 实验协议与结果分析
├── report/               # 研究报告与插图
└── website/              # 项目页面与浏览器仿真
```

## 实验文档

| 复现内容 | 文档入口 |
| --- | --- |
| 运行单图生成，比较三种模型在 GSO 与 ABO 上的表现 | [模型复现与统一评测](docs/protocols/model_reproduction.md) |
| 将图片或 GLB 导入机械臂场景，复现抓取或 LIBERO 零样本迁移 | [机械臂抓取与交互仿真](docs/protocols/robot_grasp.md) |
| 查看实验范围、数据和对照设置 | [实验框架](docs/protocols/reproduction_experiment_framework.md) |
| 将网格转换为碰撞组件，复现探针接触对照 | [网格物理准备](docs/protocols/mesh_physics_preparation.md) · [MuJoCo 接触评测](docs/protocols/mujoco_contact_evaluation.md) |
| 编辑局部点云并观察接触变化 | [点云局部编辑与物理交互](docs/protocols/point_cloud_editing.md) |
| 运行 PhysX-Omni，检查部件、物性和导出结果 | [物理属性与动态仿真](docs/protocols/physical_properties_dynamics.md) |

## 鸣谢与第三方许可

感谢以下项目和数据集的作者开放代码、模型权重与研究数据。

- **三维生成。** [SF3D](https://github.com/Stability-AI/stable-fast-3d) 和 [SPAR3D](https://github.com/Stability-AI/stable-point-aware-3d) 使用 Stability AI Community License，署名见 [NOTICE](NOTICE)。[TRELLIS.2](https://github.com/microsoft/TRELLIS.2) 和 [PhysX-Omni](https://github.com/physx-omni/PhysX-Omni) 的代码许可见 [MIT](https://github.com/microsoft/TRELLIS.2/blob/75fbf0183001ed9876c8dbb35de6b68552ee08bd/LICENSE) 和 [S-Lab License 1.0](https://github.com/physx-omni/PhysX-Omni/blob/46fa1cd0b6883d4d14431d51c3326ef80a85ef64/LICENSE)。
- **碰撞与机器人仿真。** [CoACD](https://github.com/SarahWeiii/CoACD)、[MuJoCo](https://github.com/google-deepmind/mujoco) 与 [Menagerie](https://github.com/google-deepmind/mujoco_menagerie) 提供碰撞分解、物理引擎和机器人模型。场景随附 [UR5e](website/public/studio-scene/LICENSE-UR5e) 与 [Robotiq 2F-85](website/public/studio-scene/LICENSE-Robotiq) 的许可。
- **评测与策略。** Google Scanned Objects、Amazon Berkeley Objects、PartNet-Mobility 和 EPFL 织物数据用于评测。[LIBERO](https://github.com/Lifelong-Robot-Learning/LIBERO) 提供任务环境，[Cosmos Policy](https://github.com/NVlabs/cosmos-policy) 用于零样本迁移。
- **项目网站。** 使用 Roman Hauksson-Neill 的 [Academic Project Astro Template](https://github.com/RomanHauksson/academic-project-astro-template)，遵循模板的 [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) 许可。
