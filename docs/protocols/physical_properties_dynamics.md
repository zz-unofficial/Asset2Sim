# 物理属性与动态仿真

本文包含 PhysX-Omni 三类别生成与静态评测规划，以及已有 Mesh 物性与动态实验。三类别规划使用原生生成流程；已有动态对照采用固定 **C2** 碰撞组件、米制坐标和显式物性，同一几何的不同物性条件复用组件、摩擦及求解器参数。原生导出与规范化实验副本分别保存。

## 实验配置与运行

### PhysX-Omni 三类别物理资产生成与评估任务配置

#### 1. 目标、范围与模型设置

复现 PhysX-Omni 官方预训练模型的单张 RGB → 物理理解与体素编码 → 部件 Mesh → URDF/MJCF 流程，比较 Rigid、Articulated、Deformable 三类案例的几何质量、属性表达及导出完整性。模型和几何解码器沿用上游 PhysX-Omni 与其预训练 TRELLIS Decoder，保存官方版本及实际参数。

本阶段开展生成、评价与静态资产审计。模型训练、TRELLIS.2 解码器替换、MuJoCo 加载/动力学、CoACD、跨模型物性迁移和 UR5e 交互留在既有协议或后续阶段。本节中的 Deformable 指所选 Cloth 形变表面；两个序列是两个序列级测试案例，可能来自同一块布。

规划已确认，当前进入接口与测试准备。新增数据尚未下载，关节实例、Cloth 序列/帧及最终运行清单待筛选。先用本地参考和最小样例验证接口，再接入真实新增数据，最后安排服务器三个类别的首例。

#### 2. 数据来源与实验规模

| 类别 | 来源 | 计划规模 | 新增下载 |
| --- | --- | --- | --- |
| Rigid | 本地已有 GSO32 | 2–3 对象 | 0 |
| Articulated | 第三方 PartNet-Mobility-USD | Microwave、FoldingChair 各 1 实例 | 仅两个类别 tar，合计约 80.5 MB |
| Deformable | EPFL Texture-less Deformable Surfaces | 2 个有 GT Mesh 的不同 Cloth 序列，各 1 帧 | 官方 zip，约 3.8 GB |

共 6–7 个核心输入，分别按对象和序列级案例统计。下载体量约 3.9 GB，实际解压空间按归档目录检查后记录。正式实验只整理最终选中的实例/序列依赖。

**Rigid。** 主选本地 `gso_box_v004`、`gso_mug_v005`，第三候选为 `gso_hammer_v003`；`gso_bowl_v008` 为技术筛选候补。以上输入图、Reference GLB 与渲染元数据已确认在本地存在。优先覆盖规则盒体、杯腔/把手和非对称多材料结构，按准备阶段的完整性审计冻结 2–3 个；Scissors 留在铰接语义范畴。原图、参考几何、尺寸/尺度变换、来源及已有 SF3D/SPAR3D/TRELLIS.2 结果复用原位。材料或质量标签缺失只影响对应属性指标的适用性。

本地 GSO 来源入口为 `.local/local-evaluation-20261116/gso32.jsonl`；目前路径指向已回传数据。数据准备时将实际所需文件与元数据整理为可搬迁清单，保留原有文件及运行记录。尺寸需区分原始物理尺度和评测归一化尺度，按有来源的字段使用。

**Articulated。** 来源明确标记 [AlbertS666/PartNet-Mobility-USD](https://huggingface.co/datasets/AlbertS666/PartNet-Mobility-USD)，是 PartNet-Mobility 的第三方 USD 转换。仅下载 `data/Microwave.tar` 和 `data/FoldingChair.tar`，每类选一个几何依赖完整、关节标注有效的实例。筛选并记录实际 `Object.usd`、`mobility.urdf`、per-link mesh、材质和纹理路径，以及原始对象 ID。

该仓库的 per-link 几何可能是 USD；筛选同时检查 URDF 引用是否实际可解析、USD 的米制/向上轴/嵌套变换及原始和转换后关节是否一致。用实际数据选择 USD 或 URDF 几何读取路径，渲染只依赖所需的轻量解析与 Blender 工具；不把 Isaac Sim 作为本次前置条件。标注记录来源层级，转换产生的差异单独记录。

服务器选用 Microwave `7236` 和 FoldingChair `100526`。URDF 引用的原始 OBJ 未随压缩包提供，参考几何从转换后的 USD 逐 link 提取：先移除 USD 根节点缩放，再按 URDF 关节状态变换。两者均保留原始 URDF、逐 link 网格、关节角度和渲染脚本；输入图使用中性灰材质。源文件空 base link 的 USD 引用未解析，其余视觉 mesh 数量与 URDF 相应 link 一致。物体的绝对实测尺寸尚未核实，尺寸评价以来源单位与可用的尺度标签为准。

**Deformable。** 来源为 [EPFL 官方数据页](https://www.epfl.ch/labs/cvlab/data/texless-defsurf-data/)。从有三角网格的 7 个 Cloth 序列中选两个，每序列固定一帧。逐帧核对 RGB、Depth、Normal、GT Mesh、前景掩码、相机内参与共同三角连接文件的对应关系。网格由每帧顶点与共享连接关系组成；官方说明该子集网格为 961 顶点，准备时以实际文件核验。

EPFL 的几何/法线参考来自其采集与处理流程，法线由平滑深度计算，保留该来源说明和有效像素掩码。它们用于形状与表面评价，弹性参数需要独立来源。最终序列名称和帧号根据实际下载文件确定；配对不明确的候选在模型运行前更换，或只参加有依据的指标。

全部候选、技术排除理由及备用顺序在查看模型预测前冻结。新增数据仅限这两个 USD 类别包与 EPFL zip；GSO、PhysXVerse、PhysXNet、完整 PartNet-Mobility、CLOTH3D、DOT 和其他刚性集均不在本轮下载范围。

#### 3. 有限下载与文件整理

下列为审核后执行的下载命令。本轮文档修改不执行下载；使用已有工具时复用其环境，缺少工具再在对应准备环境安装。数据根目录可设置到容量充足的本地或服务器数据盘。

```bash
export DATASET_ROOT="$HOME/datasets"
mkdir -p "$DATASET_ROOT/PartNet-Mobility-USD" "$DATASET_ROOT/articulated"

hf download AlbertS666/PartNet-Mobility-USD data/Microwave.tar \
  --repo-type dataset --local-dir "$DATASET_ROOT/PartNet-Mobility-USD"
hf download AlbertS666/PartNet-Mobility-USD data/FoldingChair.tar \
  --repo-type dataset --local-dir "$DATASET_ROOT/PartNet-Mobility-USD"

# 先查看归档目录，确认实例名称及解压后的结构。
tar -tf "$DATASET_ROOT/PartNet-Mobility-USD/data/Microwave.tar"
tar -tf "$DATASET_ROOT/PartNet-Mobility-USD/data/FoldingChair.tar"
# 两个小类别包可解压供筛选；正式目录只整理选中的实例及依赖。
tar -xf "$DATASET_ROOT/PartNet-Mobility-USD/data/Microwave.tar" -C "$DATASET_ROOT/articulated"
tar -xf "$DATASET_ROOT/PartNet-Mobility-USD/data/FoldingChair.tar" -C "$DATASET_ROOT/articulated"

mkdir -p "$DATASET_ROOT/EPFL-Deformable"
gdown '1oZFiIVb5nSRhydepK9KMxB6Nlzi5pZia' \
  -O "$DATASET_ROOT/textureless_deformable_surfaces.zip"
unzip -l "$DATASET_ROOT/textureless_deformable_surfaces.zip"
```

EPFL 官方只提供约 3.8 GB 的整体 zip 下载入口。本轮下载该归档后按目录筛选，选择性解压两个 Cloth 序列及共享标定/连接文件；使用 `unzip <archive> <实际选定路径...> -d <目录>`。序列名核验前保持为待选，不把示例路径当作真实文件，也不执行全包展开和正式目录的全量复制。

`dataset_download_manifest.md` 记录实际下载文件、URL、仓库 revision、实际字节数、下载状态、归档/解压位置、选中内容和许可；GSO 条目标注本地复用。许可与原始引用分别保留，数据和权重存放于被忽略的数据目录。

#### 4. 单图输入准备与 Ground Truth 组织

所有模型输入为独立的 512×512 RGB PNG。保留原始图片，用等比例缩放、裁剪/补边构造画布，目标占比约 65%–80%。记录像素变换、裁剪框、掩码及背景处理；选帧优先满足完整性，调整以保留目标与原始状态为准。

| 类别 | 实际输入准备 | 配对证据 |
| --- | --- | --- |
| Rigid | 复用已有 GSO 输入；需要格式转换时另存副本 | 既有样例/视角 ID、Reference Mesh 与渲染元数据 |
| Articulated | 参考实例在明确开合状态下渲染，记录关节状态和相机 | 同姿态参考部件与整体网格、URDF/USD 变换 |
| Deformable | 使用 EPFL 原始 RGB 的预处理副本 | 原序列/帧、同状态顶点与三角连接、Depth/Normal 和内参 |

EPFL 发布的 RGB/Depth/Normal 为 224×224，原始采集分辨率与发布分辨率分开记录。缩放到 512×512 只改变图像采样，不增加真实细节。用二维变换 A 保存输入处理，针孔内参相应为 K'=A K；参考深度/法线及掩码按声明的插值和有效区域处理。几何仍保留原始状态及坐标。官方几何/法线采用 OpenCV 的 X-right、Y-down、Z-forward，进入评测坐标系时保存显式变换。

Articulated 的 URDF、关节状态、标注和参考部件仅由数据准备/评价器读取；生成阶段输入单张 RGB。Deformable 的参考深度、法线和网格也仅用于评价。

每个样例维护独立 GT 入口，实际目录名采用原始对象 ID 或序列+帧 ID；共享原始文件可用清单引用，以减少重复存储。

| 类别 | GT 入口内容 |
| --- | --- |
| Rigid | Reference Mesh、对应图片/相机、尺寸与尺度链、已有的材料/质量标签 |
| Articulated | Object.usd、URDF、部件几何和变换、link/joint/parent-child、关节状态与单位 |
| Deformable | 原 RGB、Depth、Normal、有效掩码、GT 顶点和三角连接、内参、序列与帧编号 |

每个物理字段记录值、单位、来源 URL/文件、获取方式及证据类型：实测、数据集标注、第三方转换、人工标注、材料先验、模型推断。缺少可靠物性标注时值为 NA 并保存原因。人工标签与模型预测独立存储；密度、杨氏模量、泊松比的数值合理性与真实误差分表。

数据准备阶段必须产出以下文件，当前仅定义其结构，待实际筛选后填写：

| 文件 | 位置与内容 |
| --- | --- |
| dataset_manifest.csv | 每次数据准备输出目录；sample_id、category、source、object_id、sequence_id、frame_id、image、reference_mesh、sample_metadata；冻结后的选择记录可整理至 `experiments/datasets/` |
| dataset_download_manifest.md | 同目录；实际下载/复用、大小、来源和选择内容 |
| sample_metadata.json | 每样例 GT 目录；尺寸/姿态、相机、像素/坐标变换、关节、序列帧号、物理标签来源及 NA 原因 |
| 推理 Manifest JSONL | 准备目录的 `manifest.jsonl`；复用项目清单接口，与 CSV 按 sample_id 对应；冻结后可通过既有清单导出接口发布 |

跨设备打包时重定位路径并检查所有依赖。最终清单只含真实存在且已配对的文件，保留旧数据和旧实验输出。

#### 5. 官方推理流程与过程记录

1. **VLM：** 官方 `1vlm_demo.py`，保存整体/部件描述、材料、密度、杨氏模量、泊松比、affordance rank、group_info 和逐部件 64³ RLE/体素。记录解析与体素有效性；当前提示词的可供性是部件级字段，空间区域按实际输出情况记录。
2. **Geometry Decoder：** 官方 `2infer_geo.py` 调用 `decoder_each.py` 完成部件解码。项目可直接调用该官方子入口以捕获返回状态，保持相同解码方法与参数。逐部件记录 ID、体素到 Mesh 的对应、耗时、缺失/空/异常 Mesh，保存原始输出和纹理。
3. **Asset Export：** 官方 `3jsongen_update.py`，保存 URDF/MJCF 和中间 JSON，核对类别分支的实际触发。Rigid/Articulated 使用对应官方配置；Deformable 比较默认与 `--deformable 1` 的导出，复用同一次推理与解码。官方开关属于配置条件；源码适配另存记录并与原生结果分组。

当前上游 VLM 使用 `do_sample=False`、`max_length=32768`，解码使用 `seed=1`，部件 GLB 导出为 `simplify=0.5`、`texture_size=1024`。基线保留这些设置并写入解析后配置；源码版本变化时核对实际调用参数。对失败部件保存记录；对象级成功要求必需部件和类别结构完整。上游可能捕获错误后返回 0，因此按实际阶段产物判定。

阶段判定同时记录 `execution_success`（子进程返回码为零）和 `output_valid`（独立产物检查通过）。正式成功要求两者均为真；复用阶段记录 `reused` 和来源运行，本轮执行状态为 NA。VLM 检查原始部件描述、连续部件 ID、非空有限整数体素、64³ 范围及合并数组一致性，并隔离加载官方纯 RLE 辅助函数，重放 `coord_<id>.txt` 与保存的体素逐项比较。Decoder 检查每个预测部件的 OBJ/GLB 可读、非空和有限顶点。Export 检查 JSON、URDF/MJCF、部件覆盖和文件引用；属性传递错误另存审计结果。

每阶段由独立子进程串行执行，RTX 4090D 24 GB 上先结束 VLM 再加载 Decoder。运行记录保存输入清单、实际 RGB、checkpoint 路径、上游 commit、环境版本、返回码、日志、资源峰值与耗时。

Cloth 导出对照使用同一轮冻结的 VLM 和 Decoder 结果，分别创建两个新 run 目录：

```bash
asset2sim physx-omni --manifest <统一清单> --sample-id <Cloth样本ID> \
  --reuse-run <冻结生成运行> --from-stage export --no-deformable \
  --output results/raw/physx_omni/<D0运行>
asset2sim physx-omni --manifest <统一清单> --sample-id <Cloth样本ID> \
  --reuse-run <冻结生成运行> --from-stage export --deformable \
  --output results/raw/physx_omni/<D1运行>
```

每个样本保存 `frozen_generation/`、D0 的 `export_default/` 或 D1 的 `export_deformable/`，以及本次日志、文件哈希和导出参数。复制的旧 basic.xml、basic.urdf、basic_info.json 在导出前移除，使本次判定对应新产物。

柔性审计分别报告 `group_info` 非根组的 A 标记、XML 中可观察的柔性分支结果、`dim="2"` 与 elasticity 数值。分支的观察结果来自最终文件；没有对应结构时记录 `not_observed`。原始 group_info 随生成结果保留。

Microwave `7236` 的官方基线在 Decoder 网格提取时发生 24 GB 显存不足，保留该次 VLM 及失败记录。其他对象运行结束后，可复用该 VLM，在新目录启用可选显存适配：

```bash
asset2sim physx-omni \
  --manifest data/processed/physx_omni/three_category_20261117.jsonl \
  --sample-id partnet_microwave_7236 \
  --reuse-run results/raw/physx_omni/server_pilot_partnet_microwave_7236_20261117 \
  --from-stage decode --decoder-cpu-offload \
  --output results/raw/physx_omni/<新的适配运行ID>
```

该模式仅在官方 `run_decoder` 生成调用内关闭梯度；潜变量采样后将图像编码器和潜变量流模型移至 CPU，后续贴图烘焙保持原有梯度行为。它保留相同体素、部件顺序、随机种子及导出参数，运行记录中的 `decoder_cpu_offload` 标识工程适配。先比较相同输入的基线与适配结果及时间、显存；24 GB 能否完成需通过实际运行确认。

EPFL `Lr_bottom_edge/0629` 的显存适配运行已完成 Decoder 和导出。模型将输入描述为床架、枕头、床垫和毯子；其中三个 A 组导出二维 flexcomp，根组床架使用刚体表示。原始 `objs/0/0.obj` 有 352,332 个面，其中 2 个零面积三角面；原始导出保留在 `server_cloth_offload_20261117/`。独立目录 `server_cloth_repair_20261117/asset/` 从 OBJ 副本显式移除这两个面，保留顶点、材质记录和原始 GLB；修复后静态审计无结构或属性传递错误。`repair_report.json` 保存操作、前后诊断和语义误判。混合刚体/柔性结果的审计只对柔性部件要求弹性字段；语义误判仍按原始预测分析。

#### 6. 几何质量评价

复用现有几何评价器的采样、CD-L1 与 F-score 实现，冻结点数、种子、阈值及单位。输出绝对尺度和归一化形状两条轨道：前者使用有来源的原始米制参考和刚体变换，后者显式归一化；三个方向尺寸误差独立报告。缺少可靠原始尺度时保留形状指标及尺度字段审计。

Rigid 评价 CD、F-score、BBox Error、几何完整性、连通、退化、空腔/把手/薄壁。Bowl/Cup 的几何开放和材料体积问题按实际参考解释。

Articulated 的主要指标为部件数量/召回、Parent-Child、Joint Type、Joint Axis 和 Joint Origin；Joint Range、部件 CD 及关节文本描述为辅助指标。单帧图像提供的是当前姿态，运动范围误差结合图像中的可辨识性解释。先按部件语义和几何建立匹配，再计算部件数量误差、召回、缺失/额外部件、部件 CD 和定义明确的表面或体素 Part IoU。全体部件采用同一整体对齐变换，按选定输入状态比较参考几何。

Cloth 先检查相机与 Mesh 坐标及显式 `prediction_to_reference` 变换，固定姿态轨道仅应用该声明变换；缺少可靠对应时状态为 `NA_coordinate_correspondence_unverified`。归一化刚体对齐单独作为形状诊断；评价不使用非刚性配准。法线主指标采用无向点积，适合薄片双面语义，前后面解释结合参考方向记录。Deformable 评价同帧表面 CD、F-score、Surface Completeness、Normal Consistency、连通、退化、自相交与薄片完整性。完整性采用参考表面到预测表面的阈值召回并声明阈值；法线区分几何表面匹配与像素投影匹配，保存有效区域和方向约定。合理开放薄片按开放参考评价；RGB/GT 配对是定量表面指标的前置条件。

#### 7. 类别专属属性与结构评价

| 类别 | 主要内容 | 参考与统计口径 |
| --- | --- | --- |
| Rigid | 材料、密度、尺寸、质量、功能描述 | 有可靠标签时算分类/回归误差；其余报告字段、来源和合理性；多材料按部件 |
| Articulated | 部件、关节类型/轴线/位置/范围、运动学树 | 使用 URDF/USD 的可追溯结构标注，排除仅为表示而增加的辅助 link/joint 后比较语义结构 |
| Deformable | 材料、密度、Young's Modulus、Poisson's Ratio、阻尼 | EPFL 主要提供形状参考，所选样例没有实测弹性标签；报告字段完整性、数值有效性和有来源的合理区间 |

有真值时，尺寸报 MAPE，密度/质量报相对误差，杨氏模量报正值对数误差，泊松比报绝对误差。没有预测、没有参考、解析失败和类别不适用分别记录 NA 原因及有效分母；人工从材料类别推定的参数作为先验。

关节轴统一到共同坐标系后计算无向夹角，内积裁剪到合法范围。轴线位置优先采用轴线距离或参考关节点到预测轴线距离，并按物体尺度归一化；关节点欧氏距离仅用于有一致原点定义的情况。范围分别比较上下限，旋转/平移单位分开，处理轴符号翻转和 continuous joint。

GSO32 与 PartNet-Mobility 可能与模型训练数据重叠；来源关系随结果记录，本轮定位为可复核的小规模专项复现。两个 Cloth 序列按两个案例报告，物体级类别均为 Cloth，序列间的关系保留原始数据说明。

#### 8. 静态资产与属性传递审计

检查文件存在、XML/URDF 可解析、相对路径和纹理依赖、Mesh 可读性与有限值、索引和退化，以及物性字段有效性。Rigid 审计 geometry/scale/density/mass/COM/inertia；Articulated 审计 link、joint、父子树、类型、轴、原点、范围；Deformable 审计 flexcomp/对应结构、质量/密度来源、Young、Poisson、阻尼、厚度和弹性模式。

逐字段保存 `source_type`：predicted、derived、default、constant、missing；原始预测来源与最终导出值的 `export_source_type` 分开记录。URDF 的固定质量/惯性占位值按该文件审计，MJCF 根据密度或编译器推导的量按 MJCF 审计。密度乘 1000 的转换明确记录 g/cm³ 假设及原文单位是否核实。逐字段追踪 VLM 原文 → JSON → 最终文件，状态为 PRESERVED、TRANSFORMED、OVERRIDDEN、MISSING，并补充 DERIVED、DEFAULTED、DEFERRED_TO_ENGINE。记录转换公式和单位，特别标明 URDF 惯性占位值、geom 密度推导、柔性分支触发与固定阻尼。

本阶段的审计终点是静态文件。引擎编译时才确定的量记录其推导方式，留待后续加载阶段核验。`asset2sim physx-omni` 默认执行三个官方阶段；`--validate-mujoco` 可单独启用加载检查。静态评价入口为 `physx-omni-evaluate`，不导入 MuJoCo。

#### 9. 参考 PhysX-Bench 的辅助评价

保留 RQS/MCS/DCS/DQS/APS 的研究维度，使用统一多视角渲染、独立参考描述、尺寸比较及有规则的人工部件/功能核验。自定义评价以实际指标名报告；采用官方评分流程时同时保存提示词、评审模型和证据。APS 有空间预测才做区域评价，其余使用部件级语义证据。KPS/MPS 的动态评分留在后续阶段。

#### 10. 成功率、运行成本与执行位置

按冻结后的实际规模分别统计：Rigid 2–3、Articulated 2、Deformable 2 个序列案例。各类 VLM、Decoder、Export、端到端对象/案例级成功率都以该类计划输入数为分母；另报阶段条件成功率以定位瓶颈。对象/案例级端到端成功要求必需部件完整及相应类别结构有效。

部件解码成功率为成功解码部件/预测部件，同时报告有标注时的参考部件召回，区分少预测与解码失败。每个指标同时给出 n_valid/n_planned 和 NA 原因。所有类别逐样例列出，不用不同规模类别的简单平均代替分层结果。

| 环节 | 地点 | 产物 |
| --- | --- | --- |
| 本地旧数据核对、有限下载/筛选、参考渲染、配对与评价器测试 | 本机已有环境；大归档也可先放服务器数据盘 | 冻结清单、输入、GT、下载记录 |
| PhysX-Omni 环境、权重、VLM、解码及官方导出 | GPU 服务器 | 完整中间输出、部件资产、属性和阶段资源记录 |
| 几何评价、结构/物性字段审计、图表和选择性渲染 | 本机已有环境 | 指标、失败分析、报告和案例图 |

每对象/部件记录加载、VLM、解码、贴图/导出墙钟、GPU allocated/reserved 峰值、CPU RSS 峰值、输出字节数、部件数和重试；冷启动与温运行分开，同类比较保留统一硬件/参数。CPU 导出与 GPU 工作细分计时后制定服务器调度。数据与模型准备不安装到本机生成环境。

#### 11. 结果组织与交付

每个新 run_id 输出 pipeline_summary.csv、geometry_metrics.csv、rigid_attributes.csv、articulated_metrics.csv、deformable_metrics.csv、export_audit.csv、runtime_cost.csv、failure_cases.csv。所有表按 sample_id、类别、原始对象/序列/帧、阶段/部件和参数条件关联。原始 VLM、体素、几何、纹理、JSON、XML/URDF 与日志一并保留。

正式产物放在被忽略的运行目录；代码与配置、对象选择和元数据规范入库。本文维护关键操作与结论，现有动态实验结果保留原位。

#### 12. 执行门槛与验收

1. 审阅本配置，确认 2–3+2+2 的范围。
2. 先准备读取、配对、清单、静态审计、计时和失败记录接口；用已有参考与合成最小样例测试，补齐静态/加载解耦。
3. 执行两 tar 和 EPFL zip 的有限下载，核验实际文件后冻结实例与帧；生成三个数据管理文件及公共 JSONL。
4. 本机先验证几何评价器、输入相机变换、部件/关节指标及属性追踪。关节和 Cloth 的标注配对具备可复核证据后再安排 GPU。
5. 服务器先跑每类一个完整样例，含解码、导出、资源统计和回传后静态审计。根据实测部件数与耗时估算剩余 3–4 个输入及费用，再展开正式批次。
6. 正式 6–7 个输入均保留终态；失败提供阶段与原因，成功输出可追溯的中间产物。原始预测与重新导出条件关联，导出参数对照复用推理结果。
7. 本机完成几何、类别属性、静态传递、成本及案例分析；分别报告三类计数和有效分母，交付复现命令、数据记录、表格与图。

当前已实现数据准备、分阶段运行和静态评价接口，并在已有 GSO 数据及最小三类别样例上验证。USD 原始资产的转换/渲染、真实 Cloth 的目录与帧配对将在下载指定数据后联调；服务器模型与 CUDA 环境尚未实测。

#### 本机收尾评价

回传数据位于 `.local/physx_omni/server_return_20261117/`。`prepared/manifest_local.jsonl` 引用本机输入和参考几何，`runs/local_comparison_index/` 按样本关联最终采用的运行，原始运行记录保留服务器来源路径。

```bash
conda activate asset2sim-physics
asset2sim physx-omni-finalize \
  --config configs/evaluation/physx_omni_local.yaml \
  --output results/raw/physx_omni/<新的本机评价run_id>
```

配置中的 `bundle` 相对 YAML 解析；移动回传目录后更新该路径及本机清单。收尾复用现有静态评价器，以 10,000 个表面采样点评价七个输入；同时汇总全部尝试、Cloth D0/D1 和修复副本。D0 按刚体导出检查，D1 按柔性导出检查，修复副本单独列为工程处理结果。

新增输出包括 `attempt_history.csv`、`export_controls.csv`、`metric_eligibility.csv` 和 `review_template.json`。前者保留失败与恢复记录；适用性表给出固定姿态、绝对尺度、部件/关节对应和物性标签的可用情况。人工复核模板列出实际输入、参考几何、预测部件与参考关节，`verified` 初始为 false。复核时填写部件、link、joint 的对应关系及坐标证据；确认后将 `part_matches/joint_matches/link_matches` 与经过核验的变换写入新的样本 metadata，并另建清单评价。源 metadata 保留原位。

本机实际运行 `local_closeout_run01`：Rigid 3/3、Articulated 2/2 通过静态导出审计；两个原始 Cloth D1 均未通过，第一个为退化面，第二个为柔性分支未触发。独立修复后的第一个 Cloth D1 通过审计并保留 3 个二维 flexcomp。第二个 Cloth D0 通过刚体导出审计，D1 仍无 flexcomp。

`local_closeout_run01` 的逐样本几何结果如下。两侧均归一化最长边，使用整体刚体对齐；CD-L1 为归一化距离，F-score 的阈值为最长边的 2%，使用 10,000 个表面采样点、seed=0。

| 样本 | CD-L1 ↓ | F-score@2% ↑ |
| --- | ---: | ---: |
| Box | 0.0827 | 31.0% |
| Mug | 0.0747 | 19.2% |
| Hammer | 0.0124 | 82.6% |
| Microwave | 0.0717 | 34.4% |
| FoldingChair | 0.0916 | 9.8% |
| Cloth Lr_bottom_edge/0629 | 0.1023 | 10.3% |
| Cloth Lr_top_edge_2/0656 | 0.1122 | 4.1% |

七个输入的 VLM 和 Decoder 均取得有效产物，20/20 个预测部件完成解码；最终采用运行中 5/7 通过静态端到端审计。第一个 Cloth 的修复副本独立报告，原始结果的成功计数仍为 5/7。Hammer 在当前案例中形状重建最好；FoldingChair 和两个 Cloth 的较低 F-score 表明即使整体对齐后仍有明显形状差异。第一个 Cloth 的部件语义与参考 Cloth 不一致，第二个 Cloth 未触发柔性导出，显示文件可导出、几何贴合与类别表达是不同层次。

逐案例追溯实际输入与原始预测：Box、Mug、Hammer 和 Cloth 02 的准备图、运行输入及 `cond_img.png` 像素一致。Box 的 VLM 原文为 Furniture - Table，并列出桌面与四条桌腿；Cloth 02 为 Table with Tablecloth，两个部件是 Tablecloth+desktop 和 Board，且全部为固定组。两例语义和结构误判在 Mesh 解码前已出现。Mug 原始语义为 Cup Body 与 Handle，Hammer 为 Mallet Head 与 Mallet Handle；其几何异常还需结合原始部件体素与解码网格定位。

Microwave 的 VLM 原文为 Cabinet / Furniture，预测木质柜体、左右两扇门和两条旋转关节；参考 URDF 只有一条可动旋转关节。因此该例虽通过静态导出审计，类别和运动学结构均存在误判。实际输入采用中性灰渲染，未保留源材质，缺少明显的微波炉外观线索；解释模型能力时需同时考虑这一输入准备因素。

四例逐部件 GLB 与 OBJ 在应用官方 X 轴 90° 旋转后，顶点集合最大双向距离小于 9×10⁻⁹（模型原生坐标单位），导出保持了生成几何。该旋转会改变显示朝向，需要与参考姿态区分；它无法解释额外桌腿、封口或部件畸变。当前静态成功率只代表文件、网格和属性传递检查通过，重建语义与外形质量由独立评价和人工案例核验报告。

自动生成、导出对照与静态评价已经执行完成。参考部件/关节的一对一核验、输入与生成结果的视觉对照，以及有效相机坐标对应仍待本机收尾；当前关节对比和固定姿态误差的有效数量均为零。七个样本均缺少已核验的实测物性标签，密度和弹性参数仅报告模型先验及传递情况。

#### 失败归因与来源核验

2026-11-17 对本批七个样本进行离线追溯。7/7 的准备图、运行输入与官方保存的条件图像素一致；20/20 个部件的原始 RLE 经官方函数重新解码后与保存坐标一致。解析器没有发出跳过/修复信息。额外检查发现 Cloth 01 的0–9层存在重复定义，共11条额外记录；官方解析器后定义覆盖前定义且不告警。原先数值重放检查没有报告这一歧义，新增诊断将它单列为原始生成格式问题。历史成功计数对应当时的验证口径，解码可用性与表示无歧义性分别解释。

| 案例 | 最早可观察错误 | 已有证据 | 归因边界 |
| --- | --- | --- | --- |
| Box | 全局类别及部件预测 | VLM 原文为桌子，部件体素已有桌面和四腿 | 印刷图案是否诱发误判仍需输入对照 |
| Microwave | 全局类别、部件及关节预测 | VLM 为木柜、双门、两条旋转关节；参考为一条可动关节 | 灰色输入未保留源材质是已知准备差异，其因果影响待对照 |
| Mug | 部件级体素几何生成 | 杯体 z=8、63 层分别有1,155、1,007个占用格点；y=32的极端切片分别覆盖40、38个连续中心行格点；把手投影已有异常横杆 | 封口与杆状结构在 Decoder 之前已存在；后续细节误差可能叠加 |
| Hammer | 部件级几何及坐标表现 | 原始头部体素已呈方块形；官方导出有向上轴旋转 | 语义基本正确不等于比例与局部外形准确；所有细节的误差来源尚未分离 |
| Cloth 02 | 全局语义及固定分组 | VLM 为桌布与桌板，全部位于固定组；A 组为空 | 柔性开关按官方代码不会为这种分组产生 flexcomp |

官方论文 §3.1 的全局到局部机制将类别和部件层级作为后续几何预测先验，解释了错误结构的传播路径；§5 承认细节/复杂几何及外观指标仍有局限，但未为本批具体误判给出原因。[论文](https://arxiv.org/html/2605.21572v1#S3.SS1)、[局限性](https://arxiv.org/html/2605.21572v1#S5)。上游 [Issue #1](https://github.com/ziangcao0312/PhysX-Omni/issues/1) 有用户报告4/4结果不理想，当前可见回复没有维护者确认的根因，按独立失败线索使用。

GLB 转回体素坐标使用官方 `to_glb` 中 Z-up→Y-up 变换的逆矩阵；没有使用 GT 配准。四例原生 GLB 与对应 OBJ 按官方旋转后顶点集合差异小于9×10⁻⁹，导出阶段的整体旋转保持了几何。诊断图按部件着色，不表示原始贴图。复现命令：

```bash
python -m asset2sim.evaluation.physx_omni.diagnostics \
  --bundle .local/physx_omni/server_return_20261117 \
  --output results/raw/physx_omni/<新的诊断run_id> \
  --figures results/figures/physx_omni/<新的诊断run_id>
```

本次证据为 `failure_trace_run03/evidence.json`，图为 `input_voxels_mesh.png` 和 `mug_voxel_sections.png`。下一步因果验证包括：同物体改变视角或材质线索的 VLM 对照；官方示例的推理校准；同一体素在原生与显存适配 Decoder 下的结果对照。实际权重版本 metadata 尚未随回传资产保存；已有日志未见权重不匹配警告，服务器当前无法连接，待下次无卡开机补取版本记录。以上对照尚未执行。

当前七个输入均可计算归一化形状诊断。固定姿态对应、参考部件匹配和实测物性标签仍需分别核验；相应项目在评价表中保留 NA。实验结论结合输入图、参考几何及原始 VLM 描述解释。

#### 针对性复核与五个补充对象

原始七案例保留原有结果和分母。补测包含同一对象的输入对照及五个新对象。每个条件记录实际 RGB、权重版本、模型设置、部件描述、原始 RLE、体素与阶段结果。所有已选输入均报告终态，展示图另标注样本 ID 与条件。

| 复核对象 | 控制变量与产物 | 判断依据 |
| --- | --- | --- |
| Box | 同一包装盒，原正面与一个侧面占比更高的已有视角；保留原贴图，固定模型与图像处理 | 类别是否仍为桌子、是否仍生成四条腿。若类别改变，说明对视角敏感；要单独检验印刷图案，另做同机位的材质对照 |
| Microwave | 同一实例、关节状态、相机、光照和裁剪，比较灰模与可核验的源材质 | 类别、可动门和旋转关节数，参考为一条可动旋转关节。源材质缺失时，额外照片只能作为输入替代示例 |
| Mug / Hammer | 复用已保存的体素与 GLB，同坐标检查杯口、把手、锤头和手柄 | 杯口盖面、杆状把手和方形锤头已出现在体素。若需量化 Decoder 的新增偏差，再用同一体素和 seed 对比原生与卸载模式 |
| Cloth 01 / 02 | 审计原始层定义、预测组及 D0/D1 输出，沿用已保存产物 | 单列重复层、柔性组资格、有效 flexcomp 与网格缺陷；人工修复副本单独报告 |

| 新对象 | 输入与参考 | 重点检查 |
| --- | --- | --- |
| Bottle | `gso_bottle_v008`，已有 RGB 与 GLB | 瓶身、瓶颈、瓶盖与细颈比例；按参考判断是否应封口 |
| Bowl | `gso_bowl_v008`，已有 RGB 与 GLB | 开口和内腔保留，作为 Mug 封口现象的跨类别检查 |
| Frying Pan | `innerscene_frypan_v008`，[Innerscene CC0](https://www.innerscene.com/tools/library/3d-parts/frying-pan-fe1cb069)，输入图从同一个 GLB 渲染 | 浅盘内腔、长把手及两者连接；结合参考检查额外部件 |
| Safe | PartNet-Mobility-USD 的 Safe 类别，待选一个实际实例 | 优先选择锁或键盘可辨、门半开且 URDF 可解析的实例。先冻结实际可动关节数、类型和轴，数值误差须有部件匹配与共同坐标。 [数据清单](https://huggingface.co/datasets/AlbertS666/PartNet-Mobility-USD/blob/main/table.md) |
| T-shirt | EPFL 选一帧配对 RGB、深度、前景掩码和内参，待确定帧号 | 核验衣服类别、领口、袖口和柔性分组。官方三角网格仅覆盖七个 Cloth 序列；T-shirt 有效坐标对齐后可做可见表面深度误差和覆盖率，完整 Mesh CD/F-score 记 NA。 [EPFL 数据说明](https://www.epfl.ch/labs/cvlab/data/texless-defsurf-data/) |

本机已准备三个新 GSO 样本和 Box 双视角。Box 的 `004` 与原实验输入逐像素一致。替代视角 `007` 保留印刷面，同时更清楚地显示侧面与厚度。官方 demo 固定为绿色垃圾箱图，按 `split=calibration` 记录。校准检查对象类别、部件与导出产物，不纳入定量测评。

| 执行组 | 清单或配置 | 验证内容 |
| --- | --- | --- |
| 官方校准 | `data/manifests/physx_omni_demo.jsonl` | 一张官方图执行完整流水线，检查结构、部件网格及导出 |
| Box 输入对照 | `configs/datasets/physx_omni_box_view.yaml` | 同一对象的两个视角均运行至 VLM 和体素检查 |
| 补充 GSO | `configs/datasets/physx_omni_followup.yaml` | 三个已锁定对象完整运行，按开口、细颈和手柄连接检查 |

Safe 待获取实际实例。下载第三方转换的 `data/Safe.tar` 或单实例文件后，先核验 Mesh/USD、URDF、半开门的实际关节状态和锁面可见性，再向补测配置加入真实 ID。T-shirt 待从 EPFL 归档提取一个同帧案例。补测配置使用 `category: deformable`、`reference_kind: visible_depth` 和 `object_class: tshirt`，填写 `sample_id`、`sequence_id`、`frame_id`、`image`、`depth`、`normal`、`foreground_mask`、`intrinsics`、有来源的 `depth_unit_m`、`pairing_verified` 与 `pairing_evidence`。准备器保留原始分辨率的深度和掩码，同时记录 RGB 变换与新内参；静态评价将完整 Mesh 指标标为 NA。数值可见深度评价待核验预测到相机的变换并接入投影后运行。

回传的 Microwave USD 有材质绑定，但未找到可用于恢复输入外观的纹理文件或已解析的预览着色器纹理和基色值，导入还报告空 base 的引用未解析。以当前文件无法建立同机位的原材质对照，保留灰模基线。获得可溯源的源外观后，沿用相同实例、开合状态、机位和光照重新渲染。

```bash
conda activate asset2sim-physics
asset2sim prepare-physx-data --config configs/datasets/physx_omni_box_view.yaml \
  --output data/processed/physx_omni/<新Box准备目录>
asset2sim prepare-physx-data --config configs/datasets/physx_omni_followup.yaml \
  --output data/processed/physx_omni/<新补测准备目录>
```

开卡后使用服务器 PhysX-Omni 环境。先校准官方 demo，然后执行 Box 对照，再执行补充对象。将准备目录整体复制到服务器以保留清单内相对路径。

```bash
asset2sim physx-omni --manifest data/manifests/physx_omni_demo.jsonl \
  --output results/raw/physx_omni/<校准运行>
asset2sim physx-omni --manifest <Box清单> --until-stage infer \
  --output results/raw/physx_omni/<Box复核运行>
asset2sim physx-omni --manifest <补测清单> \
  --output results/raw/physx_omni/<完整补测运行>
```

语义和体素复核可在 `infer` 后结束。需要继续时，用同一清单和 `--reuse-run <前序运行> --from-stage decode` 写入新目录。阶段完成计数按本次请求的阶段解释。将原始七案例、同对象输入对照和新增对象分别列入表格；每个对象检查类别、关键部件、局部几何与输出结构，保留全部已选案例的终态。采用显存卸载时在运行记录中标记。

#### 第二轮补测结果 · 2026-11-19

本机评测表和逐样本审计位于 `.local/physx_omni/server_return_20261119/local_evaluation_02/static/`。该版本汇总第二轮回传和 `.local/physx_omni/pan_return_20261119/verified_pan_job01/` 的长柄平底锅重测。清单 `full.jsonl` 包含五个完整流程案例，Box 双视角和官方示例单列。

```bash
conda activate asset2sim-physics
eval_root=.local/physx_omni/server_return_20261119/local_evaluation_02
asset2sim physx-omni-evaluate --run "$eval_root/index" \
  --manifest "$eval_root/full.jsonl" --sample-count 10000 \
  --output "$eval_root/static_repeat01"
```

| 样本 | VLM 识别 | 静态审计 | 归一化 CD-L1 ↓ | F-score @ 0.02 ↑ |
| --- | --- | --- | ---: | ---: |
| Bottle v008 | 瓶身、瓶颈、瓶盖 | 通过 | 0.0229 | 0.491 |
| Bowl v008 | 碗与底座 | 通过 | 0.0349 | 0.430 |
| Frying Pan v008 | 锅身、长柄与连接铆钉 | 通过 | 0.0139 | 0.794 |
| Safe 101619 | 误判为书架 | 退化三角面，缺少关节 | 0.0476 | 0.386 |
| T-shirt Ll_back / 0376 | 识别 T-shirt，同时生成展示架和躯干部件 | 未生成柔性结构 | NA | NA |

五例均通过推理和解码，服务器导出检查通过 4/5，本机按目标资产类型审计通过 3/5，其中刚体 3/3、铰接 0/1、柔性 0/1。几何指标使用每侧 10,000 个表面采样点，分别归一化到最长边为 1，再作刚体对齐，四例有完整参考网格。固定姿态和绝对尺度缺少已验证的配对条件。T-shirt 参考只有同帧深度和法线，预测到相机的变换及深度单位待核验，可见表面误差保留为 NA。其三个部件被归为 E 组，`--deformable 1` 下仍未写出 `flexcomp`。

Box 的 v004 将包装盒识别为带四条腿的桌子，v007 将同一物体识别为旅行包，并预测提手和拉链。换视角改变了错误类别，两张输入均未恢复盒子语义。

旧 `gso_frypan` 归档的缩略图与实际输入均为浅色碗，原始运行保留供追溯，已从本表和统计分母移除。重测使用 `innerscene_frypan_v008`，输入和参考网格来自同一长柄平底锅。模型正确识别了锅身、长柄和铆钉，四个部件均完成解码并通过静态审计。表中的几何分数衡量整体表面，柄长和铆钉位置尚无独立误差指标。

Safe 参考 URDF 包含三个可动关节，灰模输入显示了开门结构，锁具细节较弱。预测为书架后，导出缺少铰接关节，且 `objs/0/0.obj` 有 2 个退化三角面（共 192,406 面）。官方示例正确识别垃圾箱，`objs/1/1.obj` 仍出现 2 个退化三角面（共 305,566 面）。两个 OBJ 均可读取且顶点有限，按当前静态校验规则判为无效。官方示例单列。

#### 结果分析与小改进

本组效果差的主要原因是模型对物体、部件与物理结构的判断不稳定。Box 的桌腿与提手、Safe 的书架结构、T-shirt 的展示架及固定分组，都已出现在解码前保存的模型输出。后续阶段沿用这些结构，因此可以生成外观完整的网格，却仍缺少目标资产需要的关节或柔性结构。视角和材质可见性可能影响识别，现有数据尚无法量化各因素的贡献。

我们的判断是，当前输出适合作为待审查的资产草稿。长柄平底锅说明模型在这个输入上能够同时识别类别和关键部件，并获得本轮四个可量化样本中最佳的整体几何分数。Bottle 和 Bowl 的类别也正确，但对齐后的 F-score @ 0.02 分别约为 0.49 和 0.43。评估应分别检查语义、几何、物理结构和文件有效性。要定位表面偏差来自哪个阶段，需要将上游体素、解码网格与参考逐部件对照。

可以先做三个低成本对照，以下改进尚未验证：

1. **先检查结构再解码。** 用 Box 双视角和 Safe 做小样本对照，在生成体素前单独核对类别、可见部件和连接关系。遇到歧义时要求保留不确定项。记录结构偏差能否在解码前发现，以及复核后关键部件和关节的正确率。
2. **检查柔性分组。** 对 T-shirt 增加分组到导出结构的预检。可用同一预测做一个明确标记的人工分组对照，只验证 A 组是否能按预期导出 `flexcomp`，单独记录原始模型的分组错误。
3. **修复少量退化面并复审。** 对 Safe 和官方示例的 OBJ 副本移除退化三角面，再跑静态审计，记录修复面数与剩余问题。Safe 缺失关节仍作为独立失败报告。

#### PhysX-Bench 维度的本机复核

使用本机 `.local/tools/blender-4.2.0-linux-x64/blender` 和现有 `benchmark_render.py` 渲染五个完整流程案例的展示 GLB。每例按最长边归一化，使用相同照明、25° 仰角及 0°、90°、180°、270° 四个方位。20 张渲染、输入对照图及相机配置位于 `.local/physx_omni/server_return_20261119/local_evaluation_02/visual_review_01/`。

| 案例 | 外观与跨视角复核（RQS / MCS 维度） | 描述与可供性复核（DCS / APS 维度） |
| --- | --- | --- |
| Bottle | 瓶身和标签可辨，侧面可见瓶盖与瓶颈之间的间隙 | 瓶身、瓶颈与瓶盖语义对应；间隙削弱封盖功能的可信度 |
| Bowl | 碗口和内腔可辨，侧面可见底座分离 | 碗和底座语义对应；稳定支撑仍需接触验证 |
| Frying Pan | 锅体和长柄在四视角下可辨，深色表面细节有限 | 锅身与握持部位对应；铆钉位置和实际握持能力未验证 |
| Safe | 多视角可见柜体和内部隔层 | 书架描述偏离保险柜，导出缺可动关节，开门功能未建立 |
| T-shirt | 可见衣服及额外的杆和底座 | 衣服语义对应，展示架属于额外结构，未导出柔性结构 |

多视角与描述均复核 5/5。功能判断使用部件级证据，APS 空间热图评分不适用。

尺寸复核读取五例的 VLM 原始尺寸。对有参考网格的四例，将预测尺寸与参考包围盒尺寸各自从大到小排序，再除以各自最长边。下表给出中边、短边的比例绝对误差，单位为百分点。排序后的比较衡量形状比例，未验证三轴语义或绝对尺度。完整记录见同目录的 `dimension_review.csv`。

| 样本 | VLM 预测尺寸（cm，降序） | 中边比例误差 | 短边比例误差 | 米制绝对尺寸相对误差（长／中／短） |
| --- | --- | ---: | ---: | --- |
| Bottle | 25 × 7 × 7 | 4.2 | 3.4 | NA |
| Bowl | 20 × 20 × 10 | 0.2 | 3.7 | NA |
| Frying Pan | 45 × 25 × 5 | 5.0 | 3.7 | 1.6% / 9.7% / 26.0% |
| Safe | 180 × 120 × 40 | 9.3 | 29.3 | NA |
| T-shirt | 170 × 40 × 40 | NA | NA | NA |

尺寸比例有效样本 4/5，米制绝对尺寸有效样本 1/5。平底锅原始参考 GLB 为 45.75 × 27.68 × 6.76 cm。Safe 的短边比例偏差最大，其预测尺寸来自误识别为书架的输出。T-shirt 预测包含展示架，且缺少完整三维参考，保留原始尺寸预测供追溯。

首轮七例也按同一口径复核。四视角渲染、输入对照图和尺寸表位于 `.local/physx_omni/server_return_20261117/visual_review_01/`。

| 首轮样本 | VLM 预测尺寸（cm，降序） | 中边／短边比例误差（百分点） | 多视角、描述与部件功能复核 |
| --- | --- | --- | --- |
| Box | 120 × 75 × 60 | 37.3 / 29.4 | 部分包装纹理保留，生成额外腿状结构，盒体语义失真 |
| Mug | 10 × 8 × 8 | 4.2 / 22.8 | 杯身可辨，杯口和把手形状异常，握持结构有待核验 |
| Hammer | 30 × 10 × 8 | 0.4 / 6.1 | 锤头和长柄清楚，外形有偏差，握持部位可辨 |
| Microwave | 90 × 80 × 40 | 7.7 / 13.8 | 识别为柜子，可见箱体与门状结构，未恢复微波炉语义 |
| FoldingChair | 80 × 45 × 45 | 3.3 / 13.2 | 椅背、坐面和支架可辨，折叠与支撑行为未测试 |
| Cloth 01 | 200 × 160 × 120 | 1.9 / 11.7 | 布面之外生成大块床架类结构，柔性字段无法弥补类别错误 |
| Cloth 02 | 120 × 80 × 75 | 29.4 / 31.0 | 参考布面被重建为箱桌状结构，未生成目标柔性结构 |

两批共 12 个完整流程案例，复核 48 张渲染，尺寸比例可比较 11/12，绝对尺寸可比较 1/12。首轮 Box 完整流程与第二轮 Box 双视角对照使用同一对象，双视角对照和官方示例均单列。受本机资源限制，未运行需要 Qwen 的官方评分。KPS 和 MPS 动态评分留待后续。

#### 接口使用与数据配置

本机使用已有 `asset2sim-physics` 环境。下列输出目录均取新名称：

```bash
conda activate asset2sim-physics
asset2sim prepare-physx-data --config configs/datasets/physx_omni.yaml \
  --output data/processed/physx_omni/<准备run_id>
asset2sim physx-omni \
  --manifest data/processed/physx_omni/<准备run_id>/manifest.jsonl \
  --plan --output results/raw/physx_omni/<计划run_id>
```

服务器已准备 3 个 GSO 刚体、2 个 PartNet-Mobility-USD 铰接对象和 2 个 EPFL Cloth 序列级案例。统一清单为 `data/processed/physx_omni/three_category_20261117.jsonl`；各类别的准备目录分别为 `interface_20261116/`、`articulated_prepare01/`、`epfl_prepare01/`。EPFL 样本保留原始 RGB、深度、法线、网格、相机内参及同帧核验记录。实际推理需要开卡后验证 CUDA 扩展和模型加载。

新数据选择写入 `samples`，路径相对 YAML。共同字段为 `sample_id/category/source/image/reference_mesh`，或通过 `source_manifest/source_sample_id` 复用旧清单。类别字段如下：

| 类别 | 数据接口必需字段及约定 |
| --- | --- |
| Articulated | 已渲染 RGB、同状态整体参考 Mesh、`urdf`、`joint_state`、`render_evidence`；输入 URDF 需有有效可动关节。`joint_matches/link_matches` 明确评价对应，`joint_prediction_to_reference` 声明统一坐标；未建立对应时对应指标为 NA |
| Articulated 部件 | `part_references` 记录每个参考部件的 `mesh/part_to_reference`，`part_matches` 指定一对一关系；指标沿用整体对齐，不单独拟合部件 |
| Deformable | `sequence_id/frame_id/image/depth/normal/mesh_vertices/triangles/intrinsics`，显式 `triangle_index_base`；`pairing_verified/pairing_evidence` 记录同帧核验，核心案例要求不同序列 |
| 物理标签 | `physical_labels` 中每字段保存 `value/unit/source/evidence_type/ground_truth`；模型推断和材料先验不能标记成真实 Ground Truth |
| 绝对尺度 | `absolute_scale_verified` 与正值 `reference_unit_m`；已知参考单位后，才计算模型 Dimension 声明对应的绝对尺度误差 |

数据准备保留原图并生成 512×512 RGB 副本、像素变换和更新内参；Cloth 深度/法线保留原始分辨率。参考数据和元数据采用相对路径组成可搬迁入口，原始来源路径作为追溯信息保留。URDF/USD 的完整外部几何依赖在真实实例接入时继续核验。

服务器无卡阶段已缓存模型权重及扩展源码。开卡后完成 CUDA 扩展安装，再先对一个刚体样本执行试运行：

```bash
cd /root/autodl-tmp/Asset2Sim
source /root/autodl-tmp/asset2sim-cache/env.sh
export PHYSX_BASE_READY=1
bash scripts/setup_physx_omni.sh --server
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate asset2sim-physx-omni
asset2sim physx-omni \
  --manifest data/processed/physx_omni/three_category_20261117.jsonl \
  --sample-id gso_box_v004 \
  --output results/raw/physx_omni/server_pilot_01
```

核对该样本的三阶段产物后，再按同一清单运行其余对象。GPU 扩展编译和真实推理耗时依实际 GPU 及系统状态确定。服务器统一清单目录还包含 `dataset_manifest.csv` 与 `dataset_download_manifest.md`。

服务器安装与准备模型后，复用同一命令去掉 `--plan` 执行三个官方阶段。`configs/physics/physx_omni.yaml` 默认按 Deformable 类别启用柔性导出。导出对照复用旧产物，保存新目录：

```bash
# 服务器：仅重新导出默认刚体分支，用于柔性开关对照。
asset2sim physx-omni --manifest <准备目录>/manifest.jsonl \
  --sample-id <实际Cloth案例ID> --reuse-run <原运行目录> \
  --from-stage export --no-deformable --output <新导出运行目录>

# 本机：统一几何评价、三类别静态审计与分母汇总。
asset2sim physx-omni-evaluate --run <生成运行目录> \
  --manifest <准备目录>/manifest.jsonl --sample-count 10000 \
  --output results/raw/physx_omni/<评测run_id>
```

`--from-stage decode` 可复用 VLM 结果；复用前检查实际 RGB 一致，并重新验证前序产物。每次运行记录阶段状态和来源，不覆盖原目录。`stage_timeout_seconds` 默认 null，确认服务器预算后设置；资源包装器记录 CPU RSS、Torch allocated/reserved 峰值。当前解码计时包含官方贴图和导出，字段明确标注这一范围；独立导出脚本按 CPU 阶段记录。

静态评测输出八张约定 CSV、逐案例审计和 `summary.json`。归一化几何为刚体对齐诊断，保存变换；缺少部件的几何标记 partial。缺少独立物性参考、部件匹配或共同关节坐标时，字段附 NA 原因。未计算的自相交状态单独标记。

接口测试覆盖搬迁后的清单读取、RGB/Cloth 配对、错误 Ground Truth 来源、类别分支、单位转换、惯性占位/非法惯量、轴方向与范围符号、共同部件变换、缺失对象分母、静态运行、导出恢复和超时。使用既有环境执行：

```bash
python -m pytest -q tests/test_physx_omni.py tests/test_physx_data.py \
  tests/test_physx_static.py tests/test_physx_resources.py tests/test_experiments.py
```

#### 服务器候选环境与现有入口

保留现有 `environments/physx_omni/`、`scripts/setup_physx_omni.sh --server`、`configs/physics/physx_omni.yaml` 和 `asset2sim physx-omni` 基础封装。本机不安装模型环境。候选为 Linux、Python 3.10、PyTorch 2.4.0/cu121、CUDA Toolkit 12.1、Transformers 4.50.0；版本兼容与三类别静态入口在代码准备后验证。

设备建议单卡 RTX 4090 24GB，预算允许可选 48GB；实际可用 CPU 至少 12 核、RAM 64GB、数据盘 150–200GB。环境、Hub 缓存和归档均放数据盘，完整显存与耗时由三类别首例测定。安装与权重下载命令在接口冻结后给出；已有刚体与动态实验命令见下节。

来源：[PhysX-Omni 官方代码](https://github.com/ziangcao0312/PhysX-Omni)、[PhysX-Bench](https://github.com/ziangcao0312/PhysX-Omni/tree/main/benchmark)、[PartNet-Mobility-USD](https://huggingface.co/datasets/AlbertS666/PartNet-Mobility-USD)、[EPFL 官方数据](https://www.epfl.ch/labs/cvlab/data/texless-defsurf-data/)。

### 解码前轮廓修正的 CPU 可行性验证

这次改进尝试针对 PhysX-Omni 在解码前生成的多余部件。以 Box v004 的四条假桌腿为例，设想复用一次冻结的 VLM 预测，用原始输入图的前景轮廓提供独立证据，只移除在合理投影扰动下持续落入明确背景、且可独立移除的刚性部件。CPU 预验证同时检查错误部件能否被稳定识别，以及真实手柄是否会受到误伤。两项都通过，才有依据比较原始、直接轮廓裁剪和部件级修正三组 Decoder 输出。

`silhouette_cpu_20261207_run02` 从冻结的 VLM 缓存读取预测，Hammer v003 用于校验相机映射，Box v004、同对象的 v007 和经核验的 `innerscene_frypan_v008` 用于固定设置下的诊断。四份缓存共 18/18 个部件通过官方 RLE 重放，拼接顺序与各自的 `allind.npy` 一致。每张原始 RGBA 按数据准备记录重新合成后，与冻结的 `cond_img.png` 逐像素一致。用颜色是否异于灰色背景得到的 RGB 前景，在这四张图上与非零 alpha 掩码的 IoU 均为 1.000。

官方 `dataset/1voxel_verse.py` 将网格索引解释为中心 `(ijk + 0.5) / 64 - 0.5`，训练体素由源模型绕 X 转 90° 后生成。`dataset/3generate_data_new_64_finetune_rle.py` 将同一套部件坐标与 25 个渲染视角配对，`1vlm_demo.py` 给 VLM 的是统一缩放到 512×512 的 RGB 图和文字指令。VLM 没有接收数据集相机外参。官方 Decoder 根据前景另行方形裁剪图像用于条件编码，投影诊断使用冻结的 VLM 输入像素坐标。

测试假设为体素网格和数据集渲染共享 Z 向上、原点和单位范围。投影读取该输入视角的 `camera_to_world`、垂直视场角及数据准备的像素变换。v007 的相机取自同一渲染批次的 `render_v004.json` 内 `views/007.png` 条目。每样本运行 162 个固定组合，绕 Z 旋转 0°、±10°、90°、180°、270°，统一缩放 0.9、1、1.1，横纵分别平移 0、±8 像素。每个体素中心在图像上铺开 3 像素半径的方形足迹，部件背景比例为足迹中落在 RGB 前景外且超出 8 像素缓冲的像素占比。该足迹用于诊断，记录单独提供画幅外体素中心比例，且不读取 Reference Mesh、额外图像或测试标签来选姿态。

| 样本 | 零扰动轮廓 IoU | 小扰动最高 IoU | 全部假设最高 IoU | 逐部件背景证据 |
| --- | ---: | ---: | ---: | --- |
| Hammer v003，校验 | 0.027 | 0.030 | 0.032 | 真锤柄 `l_1` 背景比例在全部扰动中为 82.4%–86.4%，锤头始终为 100%。输入里的柄接近水平，叠图中的柄近乎竖直。 |
| Box v004，独立诊断 | 0.254 | 0.266 | 0.350 | 四条假腿的背景比例下界均为 0%。`l_3` 在小扰动下横跨 0%–100%，显示判定对映射敏感。 |
| Box v007，独立诊断 | 0.873 | 0.909 | 0.909 | 两个预测提手和四个拉链部件的背景比例下界均为 0%。较高的整体 IoU 仍容许轮廓内的部件误识别。 |
| 核验长柄锅 v008，独立诊断 | 0.234 | 0.334 | 0.858 | 真手柄 `l_0` 在零扰动下为 43.2%，小扰动为 19.3%–64.3%，加入离散朝向后为 0%–64.3%。最高 IoU 出现在 270°。 |

小扰动采用 0° 和 ±10° 的旋转，保留同样的缩放和平移组合。表中最高 IoU 仅用于检验敏感度。CPU 诊断执行成功 4/4，可靠自动判定 0/4，跳过 4/4。

**探索结论。** 本轮结果支持在这四个样本上停止采用“数据集相机直接投影预测体素，再按单视角轮廓删件”的改进路径。Hammer 和长柄锅显示，投影偏差会让真实手柄落入背景。Box v004 的假腿又会随投影扰动移入前景，缺乏稳定的删除证据。Box v007 揭示了单视角轮廓的另一项局限：即使整体轮廓高度重合，轮廓内的假提手和拉链仍可能保留。轮廓证据的适用范围因此限于投影经过独立验证、且明显超出输入轮廓的几何。实验停在 CPU 验证阶段，缓存改写、三组官方 Decoder 对照、最终 Mesh F-score@2% 和参考表面召回均未运行。

在仓库根目录复跑 Box v004 的 CPU 诊断，输出目录须为新路径。其余样本的缓存、数据与相机路径均记录在各自的 `projection.json`。本次使用 `dlcv-task3` 的 Python 3.12.16、NumPy 2.5.5 和 Pillow 13.0.0，复用了本地缓存，没有安装模型环境。

```bash
PYTHONPATH=src ~/miniconda3/envs/dlcv-task3/bin/python \
  -m asset2sim.experiments.physx_projection \
  --asset .local/physx_omni/server_return_20261119/results_ready/box004/gso_box_v004/ours_demo/asset \
  --metadata data/processed/physx_omni/followup_box_view_run01/gso_box_v004/sample_metadata.json \
  --camera-record .local/server-backups/cfgpu-20261115/data/processed/gso32_gpu_20261115b/gso_box/render_v004.json \
  --upstream third_party/PhysX-Omni \
  --output results/raw/physx_omni/silhouette_cpu_recheck/box004
```

本次结果位于 `results/raw/physx_omni/silhouette_cpu_20261207_run02/`。各样本目录保存 `input.png`、RGB 前景、原始 alpha、按部件着色的 `yaw_*.png` 和逐扰动 `projection.json`。

### 三维见证体素分诊与逐部件碰撞

体素分诊从冻结的 VLM 产物开始。每个外部网格需提供能核对的同图来源。SF3D 和 SPAR3D 的 `input.png` 可能已经裁剪，这时从该生成运行的 `inputs.jsonl` 读取原始输入并与冻结 RGB 核对。候选见证两两对齐并计算 F-score@5%，采用唯一满足 0.70 门槛的最大子集。存在多个同规模合格子集时弃权。预测整体和最大部件分别作 90° 旋转搜索及刚体 ICP，选对完整预测双向表面得分更高的变换。所有配准与修复只用冻结预测及同图生成网格。

- `PASS_PRESERVE` 复制原有描述、RLE 和数组，复用对应的已解码网格。
- `REPAIR_PART_VOXELS` 要求局部反证和删后整体覆盖。删件使用各见证的无支撑比例和共同外部空间。去重只移除和保留主体重叠的部件，其独有体素须在见证的共同外部空间。开放见证无法对实体外部提供肯定证据。薄盖先由三层内部空腔定位，再用各见证的射线检查上方开口和下方凹陷。小范围外部刻蚀还要求保留部件的体素连通性。
- `REPLACE_SINGLE_BODY` 要求候选在构造时留出的见证上提高表面得分，并通过厚度分歧和真实部件保护检查。全部已配对见证的厚度比例极差超过 1.8 时，回退弃权。进入回退时作废旧尺寸和物性，写出供官方导出的整数厘米尺寸及显式占位物性。
- `ABSTAIN` 保留输入及跳过原因。铰接和柔性案例只做静态审计，分别记录缺少运动组和疑似织物落入固定组的告警。

在 `asset2sim-physics` 环境从仓库根目录运行以下命令。使用新输出路径，日志记录在样本目录下的 `intervention_report.json`。

```bash
python -m asset2sim.experiments.physx_voxel_audit \
  --source .local/physx_omni/server_return_20261119/results_ready/box004 \
  --sample gso_box_v004 --category rigid \
  --witness data/generated/sf3d/generation_core/gso32_quality_review_20261116/gso_box_v004/mesh.glb \
  --witness data/generated/spar3d/generation_core/gso32_quality_review_20261116/gso_box_v004/mesh.glb \
  --witness .local/server-backups/cfgpu-20261115/data/generated/trellis2/practical_export/gpu_native_20261115h/gso_box_v004/mesh.glb \
  --output results/raw/physx_omni/voxel_audit_recheck
```

只有报告中 `output_valid=true` 且 `decode_required=true` 的样本进入官方 Decoder。新缓存已按官方坐标顺序回写逐部件 RLE，重新拼接并通过 `check_stage("infer")` 和官方 RLE 重放。服务器复用原样本清单和生成配置，使用 `asset2sim physx-omni --manifest <原清单> --sample-id <样本> --from-stage decode --reuse-run <外挂输出根目录> --output <新解码目录>`。碰撞配置的 `corrected` 指向新解码的样本资产目录，`intervention_report` 指向对应体素报告。PASS 样本由比较程序核验后直接复用 B1。

接触矩阵包含原始网格 C0、原始网格 C2、外部网格 C2、修正后网格 C2。各部件使用同一个整体尺度和平移，保留相对位置。C0 是按原始部件 OBJ 重建的单凸包受控基线，原始 `basic.xml` 的声明另行记录。C2 在所有条件统一启用 CoACD 预处理，独立生成并逐个加载凸组件。全部条件使用最长边 0.20 m、质量 0.10 kg、同一个居中惯量和摩擦系数 0.5。参考网格只出现在评测阶段。容器使用声明的同一 XY 探针路径，半径 15 mm，以 0.5 mm 步长记录首次接触与可进入行程，参考接触用三角面距离直接计算。刚体沿用落体、放置及推动任务，额外记录最终姿态倾角。

```bash
python -m asset2sim.simulation.physx_contact \
  --spec configs/physics/physx_contact_smoke.yaml \
  --output results/raw/physx_omni/contact_bridge_recheck
```

`voxel_audit_run04` 完成 7/7 份缓存校验，Bowl 原样放行，其余 6 份弃权。Box v004 的全部已配对见证厚长比约为 0.530、0.254、0.141，触发厚度保护。Box v007 缺少够用的同图见证，Hammer 有两个互验合格的见证对，无法选出唯一子集。Mug 的局部修正证据不足，单体替换会丢掉可能真实的把手，因此弃权。Safe 与 T-shirt 分别产生运动组、固定织物告警。合成数据另行走通原样放行、重叠部件去重和单刚体替换。修改后的两组导出缓存均通过官方 RLE 重放。本次真实缓存没有触发改写，修正后的官方 GPU 解码和端到端改进仍待验证。

`contact_bridge_run04` 完成了 Bowl 和 Box v004 的本机受控验证。Bowl 参考探针首次接触中心高度为 −27.0 mm，B0 和 B1 分别为 49.0 mm 和 3.5 mm，误差由 76.0 mm 降至 30.5 mm，探针中心在各自网格顶部以下的进入深度从 0 增至 30.7 mm。SF3D 直出 B2 的接触高度为 −36.5 mm，误差 9.5 mm。Ours 原样放行并复用 B1，因此 Bowl 上测到的是碰撞分解收益。Box v004 的 B0/B1 推杆测试均等待稳定超时，记录为无效，B2 执行完成，Ours 记录弃权。表格和逐条件 JSON 保存在该运行目录。

#### Mug 封口的本机修复验证

Mug v005 是开发样本。上一版要求连续三层都有闭合轮廓，实际只有距顶部一格的第 62 层闭合。修正后的候选提取要求封盖正下方有完整杯沿，更低的两层有连续空腔且杯壁位于杯沿两格以内。它找到第 63 层的 936 个封盖候选。在原有整体和主部件两种配准下，所有见证同时支持的比例分别为 71.2% 和 62.7%。同时满足两种配准的 377 个体素不足以让 15 mm 球形探针穿过杯口。切片和诊断保存在 `voxel_cap_counterfactual_run01/gso_mug_v005/`。

新增的封盖专用分支用候选外的几何配准，分别向每个见证拟合，再由未参与这次拟合的见证检查候选上方无阻挡、下方有凹陷。仅在共同证据覆盖至少 95%、留出见证的表面召回变化不低于 −1 个百分点、F-score@5% 上升且球形探针可多进入至少一个半径时刻蚀。整件删除仍使用原有的整体召回门槛。

`voxel_local_followup_run02/gso_mug_v005` 中，三个见证轮换拟合所得的六次留出检查均支持这 936 格。固定各自配准后，F-score@5% 增加 0.0166–0.0250，留出表面召回在六次检查中均保持原值。杯身由 10,492 减至 9,556 格，全部删除位于第 63 层，把手的 1,150 个体素逐项一致。将体素视为单位立方体时，球形探针首次接触的中心高度由 67.625 降至 12.625 格，接触从杯口移至杯底。改写缓存通过官方 RLE 重放和输入清单核对。Bottle v008 的三个部件均未形成封盖候选，活动瓶盖随原缓存保留。Hammer、核验长柄锅均因见证条件不足保留，Hammer 还表明仅看体素切片会产生非容器候选。

`contact_local_followup_run01` 使用现有解码缓存补齐了 B0/B1/B2 对照。Mug 在原始网格的 C0 和 C2 下进入深度均为 0，两组首次接触高度相对参考的绝对误差为 145.0 和 146.0 mm。SF3D 直出 C2 的进入深度为 89.9 mm，误差 23.5 mm。Bottle 三组进入深度均为 0，原始 C2 的接触高度与参考一致。Hammer 三组均完成落体和放置，但推杆均等待稳定超时。这批对照的 Mug Ours 仍处于等待修正网格的状态。

修正缓存已通过 `mug_repair_decode_plan01` 的命令规划。实际解码使用已准备官方 Decoder 的环境，并复用同一输入与原参数。

```bash
asset2sim physx-omni \
  --manifest data/processed/physx_omni/interface_20261116/manifest.jsonl \
  --sample-id gso_mug_v005 --from-stage decode --until-stage decode \
  --reuse-run results/raw/physx_omni/voxel_local_followup_run02 \
  --output results/raw/physx_omni/mug_repair_decode_run01
```

解码后，将 `configs/physics/physx_contact_followup.yaml` 中 Mug 的 `corrected` 指向新资产目录，在新结果目录复跑接触矩阵。当前本机 RTX 5060 可用显存约 8 GiB，未找到官方 Decoder 权重与配套环境，实际 GPU 解码和修正网格的 C2 对照尚未执行。体素探针与现有网格的 MuJoCo 结果分别记录。

#### 统一服务器批次

`.local/physx_omni/voxel_server_batch02.tar.gz` 包含修正 Mug、原始 Box v007、核验长柄锅三份缓存，以及单独用于 SF3D、SPAR3D 的同视角原始 RGBA。三份缓存均通过官方 RLE 重放，原始渲染合成后与冻结 VLM RGB 一致。原始与修正资产的两次固定解码使用同一个 Decoder 配置，从 `decode` 起跑。Box v004 保留本机的弃权记录。新版包同步了候选比较逻辑。

同步当前 Asset2Sim 代码和官方子模块后，在服务器仓库根目录解压并运行。四个环境名称可在包内 `RUN.md` 中查阅和覆盖。

```bash
tar -xzf /path/to/voxel_server_batch02.tar.gz
bash scripts/run_physx_voxel_server.sh voxel_server_batch02 \
  results/raw/physx_omni/voxel_server_batch_retry01
```

批次固定解码修正 Mug 和原始 Box v007，并用 SF3D、SPAR3D 分别生成 Box v007 和核验长柄锅的两个同图见证。GPU 见证输出可直接交给 CPU 分诊，只有满足 `output_valid` 和 `decode_required` 的样本才进入修正解码。旧批次 `voxel_server_batch01` 保留失败记录。重跑目录为 `voxel_server_batch_retry01`，接触评测配置读取同名回传目录。队列在 `stages.tsv` 记录各阶段的完成、失败、超时或跳过，保存逐阶段日志并继续运行后续任务。每个推理阶段默认限时 30 分钟，可通过 `ASSET2SIM_STAGE_TIMEOUT` 覆盖。

AutoDL 无卡预检使用数据盘上的四套 Conda 环境。正式队列前运行 `bash /root/autodl-tmp/preflight-asset2sim-voxel.sh`，检查 Decoder 扩展、两类 DINOv2、RGB 去背景所需的 U2Net、见证模型及 CLIP 权重的离线可用性，并重放三份冻结缓存的 RLE。预检通过后，开卡并在仓库根目录先运行 `source /root/autodl-tmp/asset2sim-voxel-env.sh`，再执行上述队列。首个实际 Decoder 导出和见证模型生成用于验证 CUDA 运行链。本轮无卡预检的 7 项均通过。U2Net 使用 ONNX Runtime 的低内存设置在冻结的 512 × 512 RGB 输入上完成前景掩码测试。预检日志位于服务器数据盘的 `logs/preflight-voxel-final.log` 和 `logs/u2net-serial.log`。

回传后固定物性，比较原始网格 C0、原始网格 C2、SF3D 直出 C2 和分诊后网格 C2。Mug 检验开口接触，Box v007 检验轮廓内的错误部件，核验长柄锅检验真实手柄保留。分诊弃权和解码失败计入对应条件的分母。

这是首批端到端验证。Mug 是开发样本，Box v007 是开发对象的另一视角，长柄锅是回顾性保护对照。回传后用下节覆盖配置优先读取新批次见证，并复查四态分布。对有效改写，以同一参考网格比较原始体素和修正体素各自解码得到的网格，报告 F-score@2% 和参考表面召回。真实样本的全局回退及规则冻结后的独立对象验证尚待补齐。

本机已补完核验长柄锅的 C0/C2 原始网格对照。`contact_frypan_local_run02` 中两组落体和放置均稳定，两组推杆均发生接触并完成试验，末态均未满足稳定判据。外部网格与 Ours 待服务器见证和分诊结果。服务器包已在不同目录解压验证两项官方解码计划、两个见证配置和条件解码分支，条件分支使用模拟的作业返回结果。

```bash
python -m asset2sim.simulation.physx_contact \
  --spec configs/physics/physx_contact_followup.yaml \
  --output results/raw/physx_omni/contact_server_followup01
```

#### 完整服务器批次与回传评测

在已有 10 份历史缓存外，预先选定 4 个独立刚体对象。蜗牛卷尺、三格编织托盘、文件分隔架和烘焙纸盒分别覆盖小型异形体、开口与分隔结构、薄壁和盒状主体。输入视角沿用现有公开 GSO 清单，选样时尚未查看这些对象的 PhysX-Omni 预测。首份成功的官方 VLM 预测冻结后供原始基线和修正组共同使用。参考网格留在本机评测端。分诊照用冻结阈值和弃权规则，有效改写才追加修正解码。

本地打包使用 `asset2sim-physics` 环境和已有首批解压目录。代码与打包目录同步到服务器，服务器使用已配置的模型环境。

```bash
python -m asset2sim.experiments.physx_voxel_full prepare \
  --first-bundle .local/physx_omni/voxel_server_batch02 \
  --output .local/physx_omni/voxel_server_full01

# 在服务器仓库根目录，实验包已同步到 voxel_server_full01
source /root/autodl-tmp/asset2sim-voxel-env.sh
bash scripts/run_physx_voxel_server.sh voxel_server_full01 \
  results/raw/physx_omni/voxel_server_full01
```

独立样本比首批多一步官方 VLM 推理。其预检检查 `configs/physics/physx_omni.yaml` 配置的官方 PhysX-Omni checkpoint、Qwen processor 的离线缓存和 `flash_attn` 导入。预检失败时旧样本的任务仍继续，缺失的独立样本和无法解码的分支保留在 `stages.tsv`。完整队列计划包含 12 次见证生成、4 次独立 VLM 推理和 6 次固定解码，另有最多 6 次由分诊决定是否执行的解码。已有原始网格从本机复用。

2026-12-09 的服务器批次完成了 4/4 个独立对象的 VLM 推理、12/12 个同图见证和 7 次有效解码。首轮失败保留在 `voxel_server_full01` 原始日志中。Box v007 首次解码显存不足，重跑原始与修正两组均使用同一个 CPU offload 设置。见证模型的离线快照解析失败后，通过显式指定主权重和 DINOv2 的本地路径恢复。4090 上 Mug 修正、Box 原始、Box 修正解码分别耗时 250.1、311.6、347.2 s，峰值预留显存分别为 19,788、8,480、8,378 MiB。时间包括官方 Decoder 的后处理和网格导出，Mug 和 Box 的显存条件不同。

无卡回传后，已按 SHA-256 核对归档，并检查 7 份解码资产、4 份新增冻结预测、12 份见证及 6 份服务器分诊报告。原始尝试、恢复批次和见证重跑结果分开保存，通过 `results/raw/physx_omni/voxel_server_full01/return_sources.json` 绑定到同一评测入口。下列命令生成 14 份缓存的四态覆盖表、11 个网格样本的几何指标及固定物性接触矩阵。Safe、Microwave 和 T-shirt 只计入覆盖表的静态审计。

```bash
python -m asset2sim.experiments.physx_voxel_full evaluate \
  --run results/raw/physx_omni/voxel_server_full01 \
  --output results/raw/physx_omni/voxel_full_evaluation01
```

#### 按结构错误类型复核覆盖范围

局部编辑现在独立评估只删件、只修局部几何和二者组合。三组共享同一配准、原始体素基线及覆盖规则。通过局部证据和覆盖检查的候选按最弱见证上的 F-score 增益选择，增益相同时优先改动较少的候选。单刚体回退仍检查深度分歧、正确部件的保留风险，以及留出见证上的改进。封盖专用拟合保留为局部修复的一个分支。

```bash
python -m asset2sim.experiments.physx_voxel_batch \
  --spec configs/evaluation/physx_voxel_coverage.yaml \
  --output results/raw/physx_omni/voxel_coverage_recheck
```

`voxel_coverage_run01` 包含 10 份缓存、9 个对象，按错误类型及样本角色保存有效、放行、改写、弃权与失败的数量。Mug、Box v004 和 Hammer 是开发样本，Box v007 是同一开发对象的另一视角。Bottle、Bowl 和核验长柄锅是已有的回顾性保护对照。三个铰接或柔性样本单列静态审计。结果为 1 份局部改写、1 份放行、8 份弃权。该历史批次中的删件与整体回退仅有合成测试证据，当时尚无独立对象。后续完整批次的实测见下节。

#### 回传后配对结果

[覆盖结果](../../results/raw/physx_omni/voxel_full_evaluation01/coverage/coverage.csv)包含 14 份缓存、13 个对象。Box 的两个视角属于同一对象。14/14 份缓存的审计均成功并产出有效结果。分诊有效性表示规则执行和证据记录有效，改写及物理试验的有效性分别统计。

| 样本角色 | 计划缓存 | 放行 | 局部改写 | 单刚体回退 | 弃权 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 开发样本，Mug、Box v004、Hammer | 3 | 0 | 1 | 0 | 2 |
| 开发对象的另一视角，Box v007 | 1 | 0 | 1 | 0 | 0 |
| 回顾性保护，Bowl、Bottle、核验长柄锅 | 3 | 1 | 0 | 0 | 2 |
| 实验范围审计，Safe、Microwave、T-shirt | 3 | 0 | 0 | 0 | 3 |
| 冻结规则后的独立对象 | 4 | 0 | 0 | 0 | 4 |
| 合计 | 14 | 1 | 2 | 0 | 11 |

四个独立对象均完成官方 VLM、原始解码与分诊，使用同图的 SF3D 和 SPAR3D 网格。卷尺被预测为指尖陀螺并声明转动组，编织托盘被预测为带盖篮并声明滑动组，两例进入静态审计。文件分隔架因见证不一致弃权。烘焙纸盒的见证互验通过，但局部改写证据不足。四例的最终改写率为 0/4。Box v004 因三份见证的厚长比范围为 0.141–0.530，触发厚度保护，保留原预测。

[最终网格评分](../../results/raw/physx_omni/voxel_full_evaluation01/decoded_geometry.csv)的主指标使用整件最长边归一化、90° 旋转搜索和刚体 ICP，每侧面积采样 10,000 点，主结果用种子 195。参考网格只用于后验评分。原始网格有效 11/11，Ours 有效 3/11，其中两例有实际改写，一例复用放行网格，八例弃权保留为跳过。

| 对象 | F-score@2%，原始 → 修正 | 参考表面召回@2%，原始 → 修正 | 实际改动 |
| --- | ---: | ---: | --- |
| Mug v005 | 0.2006 → 0.2990 | 0.2000 → 0.2881 | 去掉 936 个封盖体素，体素把手原样保留 |
| Box v007 | 0.7678 → 0.8161 | 0.7474 → 0.8004 | 删去原 ID 2–5 的四个拉链部件，保留两组提手体素和主体，仍为 Travel Bag |
| Bowl v008 | 0.4274 → 0.4274 | 0.3492 → 0.3492 | 原样放行，直接复用原网格 |

`fixed_original_alignment.csv` 给修正网格沿用原始网格的全部变换，使用 195、196、197 三个表面采样种子。Box 的 F-score@2% 仍提高 4.4–4.6 个百分点。Mug 提高 0.6–1.2 个百分点，主指标的增益对配准敏感。

[接触矩阵](../../results/raw/physx_omni/voxel_full_evaluation01/contact/contact_summary.csv)完成了 44 个计划条件的统计。每个刚体样本的容器探针或三项动态测试按整条件判断有效性。

| 条件 | 计划 | 执行完成 | 有效 | 执行完成但无效 | 跳过 |
| --- | ---: | ---: | ---: | ---: | ---: |
| B0，原始网格 C0 | 11 | 11 | 7 | 4 | 0 |
| B1，原始网格 C2 | 11 | 11 | 8 | 3 | 0 |
| B2，SF3D 直出 C2 | 11 | 11 | 7 | 4 | 0 |
| Ours，分诊后网格 C2 | 11 | 3 | 3 | 0 | 8 |
| 合计 | 44 | 36 | 25 | 11 | 8 |

11 个无效条件中，10 个在推动前等待稳定超时，文件分隔架 B1 的推杆未接触目标。Ours 的 8 个跳过均由弃权产生。3 个有效条件包含 Mug 和 Box 的改写，以及 Bowl 放行后复用 B1。Bowl 保持原网格，仅从 C0 换成 C2，球中心进入深度由 0 增至 30.7 mm，首次接触高度误差由 76.0 降至 30.5 mm。这一对照量化了单独更换碰撞分解的效果。

Mug 的四条件探针均有效。球中心进入网格顶部以下的深度在 B0、B1、B2、Ours 分别为 0、0、89.9、181.0 mm，参考网格为 87.7 mm。首次接触高度相对参考的绝对误差分别为 145.0、146.0、23.5、50.5 mm。B1 显示更换碰撞分解无法打开原模型的封口。Ours 允许探针进入，但深度超过参考约 93 mm。直接对三角面测得修正网格进入深度 183.5 mm，表明过深在碰撞编译前已经存在。这条轴线的探针结果支持开口改善，杯腔深度仍有明显误差。记录在 `contact_priority_gso_mug_v005/` 和 `mug_decoded_triangle_probe.json`。

Box v007 的四条件落体、放置、推动共 12/12 个试验完成。B1 和 Ours 均稳定，放置末态倾角分别为 0.040° 和 0.377°，参考网格 C2 为 0.345°。物体在推动方向的位移分别为 88.16 和 87.73 mm，参考为 87.74 mm。推动旋转分别为 4.37° 和 2.15°，参考为 4.11°。因此放置倾角与推移更接近参考，推转误差却增大。参考网格落体在该窗口内未达到稳定判据。Box 的证据支持去除与保留部件完全重叠的预测拉链后改善形状，并呈现混合的动态变化。记录在 `contact_priority_gso_box_v007/` 与 `contact_box_reference/`。

两次真实改写均提高了最终网格的对齐几何分数。Mug 的探针结果还验证了局部开口变化能够传到碰撞体，Box 的动态指标则有不同方向的变化。接触对照固定物性为 0.10 kg、摩擦系数 0.5、最长边 0.20 m，结果只支持比较几何干预效果。单刚体回退在本轮真实对象中触发 0 次，真实质量、摩擦和绝对尺度没有实测恢复结果。

#### SPAR3D 优先的见证消融

在 `voxel_full_evaluation01/spar3d_priority_cpu01/` 复用同图网格和冻结预测。首先让 SPAR3D 作为配准锚，将两见证的 F-score@5% 门槛从 0.70 降到 0.60，并测试以 SPAR3D 单独提出局部改写候选。单见证诊断阻止单刚体回退。随后以 0.45 门槛运行双见证分诊，确认长柄锅和文件分隔架进入后续判据时的结果。0.45 是诊断时选取的阈值，正式配置维持 0.70。参考网格只用于事后评分。

长柄锅与文件分隔架的见证互验分数分别为 0.495 和 0.542。0.45 允许两者进入后续分诊，分别因厚度分歧和留出见证未支持回退而弃权。烘焙纸盒的互验分数已经为 1.000，仍因局部编辑证据不足弃权。仅用 SPAR3D 的局部候选同样没有改写这 3 份缓存。卷尺和编织托盘受运动组规则限制，未复测。

Box v007 用作原规则已成功的对照。SPAR3D 作为锚只提出 10 格刻蚀，单用 SPAR3D 时只提出 8 格刻蚀。两组候选均保留了原规则删去的四个拉链部件。沿用原始体素配准后，两个候选的参考 F-score@2% 均与原值约 0.7957 相当。SPAR3D 的独立网格分数在长柄锅和文件分隔架上较高，SF3D 在 Box v007 上较高，烘焙纸盒两者持平。该比较使用参考网格事后评分，不能据此逐样本指定见证。[消融原始表](../../results/raw/physx_omni/voxel_full_evaluation01/spar3d_priority_cpu01/summary.csv)

讨论中提出的另一种分工是用 SPAR3D 生成局部候选，再让 SF3D 检查候选区域的反证，允许两模型在改动以外的区域存在分歧。本轮完成的是全局一致性门槛和单见证候选的消融。局部反证分工尚无实现或实测，整件替换仍应有留出证据。消融没有进入 GPU 解码，也不改变原分诊规则。

#### 实验结论

本次实验支持保留带弃权机制的免训练局部修正。它在开发样本 Mug 和同一开发对象的另一视角 Box v007 上实现了两种可复核的改善。Mug 恢复开口通行，但杯腔深度误差仍明显。Box 去除四个预测拉链并提高表面覆盖，但两组错误提手和旅行包类别仍保留。Bowl 的对照显示碰撞分解本身可以带来接触收益。4 个独立对象未改写，较宽松的见证规则也未提供新的可验证修复。至此结束本轮实验，已验证的结论限于这两类局部修正及规定的接触条件。

### 环境、命令与物性

#### 安装和运行

先完成 [MuJoCo 协议](mujoco_contact_evaluation.md)中的 Task 4A 三个批次。物理环境不需要 CUDA；视频使用 MuJoCo EGL 离屏渲染及 imageio-ffmpeg 编码。

```bash
bash scripts/setup_physics.sh
conda activate asset2sim-physics
asset2sim dynamics-eval --config configs/physics/dynamics.yaml \
  --output results/physics/dynamics/<新run_id>
```

默认配置选择 Reference、SF3D、SPAR3D 的 `debug_box_v0`。可在配置的 `assets` 中更换已有 Task 4A 批次、样例及碰撞条件；同一资产的所有物性配置会复用指定条件。生成资产要求原批次已通过 `physics-index`。输出目录必须不存在：`run.json` 保存配置、物性、来源、分母、各次时间和失败原因，`summary.csv` 是逐试验汇总；各试验目录保存可重新加载的 `scene.xml`、碰撞组件副本、`trajectory.csv` 和 `simulation.mp4`。输出保存在被 Git 忽略的 `results/`，结论写入本文。

#### 物理参数与实验

- **baseline**：所有资产质量均为 0.10 kg；以准备后网格的轴对齐包围盒中心为质心，按均匀实心盒计算惯性。相同方法不意味着不同几何具有相同惯量。
- **mesh_fixed_mass**：仍为 0.10 kg，但从准备后原始网格的封闭体积计算均匀密度质心与完整惯性张量，惯性按质量缩放。与 baseline 的差异可用于观察质心/惯性假设。
- **material_prior**：同一网格体积、质心与惯性计算，假设均匀实心且密度为 **600 kg/m³**，作为类木材的演示先验；未根据纹理推断材料，也未测量真实密度、空腔或壁厚。

网格体积估计只接受 Task A 诊断为 `ready` 的水密、方向一致、正体积网格。条件不满足时记录 `property_estimation` 失败；AABB 基线独立记录其假设。惯性在质心处计算，使用 `fullinertia` 写入 MuJoCo，并校验编译后的质量、质心及完整惯性张量。网格体积来自原始网格；自相交情况需另行检查。[trimesh 质量属性](https://trimesh.org/trimesh.html)及 [MuJoCo 惯性参数](https://mujoco.readthedocs.io/en/3.3.5/XMLreference.html)对体积和惯性坐标有相应约定。

共同物理设置：重力 `(0, 0, -9.81)` m/s²、时间步 0.002 s、摩擦 `(0.5, 0.005, 0.0001)`、margin/gap 为 0、Newton 求解器迭代 100 次，三组均使用相同 `solref`/`solimp`。这些接触参数为实验设定值。

| 实验 | 初始条件与控制 | 主要记录 |
| --- | --- | --- |
| 自由落体 | 碰撞体最低点距地面 0.15 m，初速为零，模拟 2 s | 首次接地时间、位姿与速度、落地后运动 |
| 稳定放置 | 最低点距地面 0.001 m，初始姿态取准备后坐标，模拟 2 s | 接触、最终速度、最后 0.5 s 高度变化、相对初始转角 |
| 受控推动 | 至少等待 0.6 s，物体连续 0.2 s 接地并满足稳定速度及高度波动阈值后，按当前碰撞体世界 AABB 放置推杆；目标沿 +X 移动 0.12 m、持续 1 s | 稳定等待时间、推杆是否接触、开始后位移、转角、末态稳定性 |

球形推杆是带滑动关节和位置驱动的动态刚体。推杆半径 0.015 m、质量 0.20 kg、初始间隙 0.03 m，驱动和接触参数对所有组一致。稳定后按各组当前包围盒放置是统一的试验规则，不读取参考几何；因此实际推杆世界坐标可能不同，逐试验记录在 `run.json`。等待至 3 s 仍未稳定时记录 `settle_timeout`，不放置或启动推杆；无推杆接触、非有限状态、MuJoCo 警告及视频失败也记为无效/失败。视频标明等待、推动、保持或等待超时阶段。

`stable` 只表示末态接地、线速度 < 0.02 m/s、角速度 < 0.2 rad/s 且末尾 0.5 s 高度范围 < 0.002 m；初始与末态之间的姿态变化另行记录。轨迹每 0.02 s 记录一次 body 位置、质心、姿态四元数、自由关节速度、接触状态和推杆位置/驱动力。MuJoCo 接触状态来自最近一次步进的碰撞计算，时间分辨率为一个时间步；角速度分量遵循 MuJoCo 自由关节约定。推动位移从推杆开始时的物体位置计算，不把此前放置阶段位移计入。

每个试验另执行 3 次不渲染的重复仿真，记录每次 `mj_step` 总墙钟时间、实际步数及有效/计划次数；等待稳定的推动试验可能长于两秒，因此同时记录每步平均耗时。渲染/编码时间单独记录。该计时包含步进计算，受 CPU 负载、组件数、接触和模型形状共同影响。视频为 480×360、20 fps 的离屏视图，红球为推杆；视频显示简化视觉网格，碰撞组件保持独立。

## 实验结论

### 三个 box 资产的动态结果

修正计时后，运行 `results/physics/dynamics/debug_box_run05` 使用 Intel Core Ultra 7 265K、MuJoCo 3.3.5、trimesh 4.4.1。**27/27** 个试验当时按固定 0.6 s 等待规则记录为有效，**27/27** 个视频可解码（各 41 帧），无 MuJoCo 警告；每组不渲染计时均有 3/3 个实际保存的有效重复。该历史运行采用固定等待时间；现行实验增加了推动前的稳定门槛。不同来源的碰撞组件数为 Reference 1、SF3D 4、SPAR3D 52；组件沿用已有资产。

此前 `debug_box_run04` 的计时追加位置错误：每组虽然执行 3 次重复，只保存了最后 1 次，记录中的有效/计划数为 1/1。因此旧报告中该运行的“3/3 有效重复”及其作为三次平均的耗时表不成立；`run04` 的原始记录与视频保留，以下耗时改用修复后的 `run05`。物理轨迹和推杆接触的比较不依赖该计时均值。

| 来源 | baseline 质量 kg | mesh_fixed_mass 质量 kg | material_prior 质量 kg | 网格质心相对物体原点 mm |
| --- | ---: | ---: | ---: | --- |
| Reference | 0.100 | 0.100 | 1.800 | (0.00, 0.00, 0.00) |
| SF3D | 0.100 | 0.100 | 0.922 | (1.66, -0.34, -1.51) |
| SPAR3D | 0.100 | 0.100 | 0.656 | (6.08, 2.22, -2.29) |

按均匀密度估计的网格体积分别约为 0.003000、0.001537、0.001093 m³；估计质量由归一化网格体积和假设密度共同决定。完整张量及假设保存在 `run.json`。

| 来源 | 物性方案 | 推动后 X 位移 cm | 推杆接触步数 / 1000 | 推动末态 stable | 1000 步平均耗时 ms |
| --- | --- | ---: | ---: | --- | ---: |
| Reference | baseline | 8.93 | 506 / 1000 | 是 | 4.55 |
| Reference | mesh_fixed_mass | 8.93 | 506 / 1000 | 是 | 4.46 |
| Reference | material_prior | 1.58 | 581 / 1000 | 是 | 4.45 |
| SF3D | baseline | 4.46 | 305 / 1000 | 否 | 5.81 |
| SF3D | mesh_fixed_mass | 5.13 | 254 / 1000 | 是 | 5.93 |
| SF3D | material_prior | 2.52 | 485 / 1000 | 是 | 5.87 |
| SPAR3D | baseline | 4.82 | 262 / 1000 | 是 | 10.77 |
| SPAR3D | mesh_fixed_mass | 4.80 | 259 / 1000 | 是 | 11.27 |
| SPAR3D | material_prior | 3.33 | 485 / 1000 | 是 | 11.25 |

全部 9/9 落体试验首次接地均约 0.176 s，与 0.15 m 理想自由落体约 0.175 s 接近，与本设置的初始距离和重力相符。所有 9/9 放置试验在 2 s 末满足 `stable`，但 baseline 组相对初始姿态的转角约为 Reference 0°、SF3D 22.1°、SPAR3D 75.3°。SF3D baseline 推动末态未达到稳定阈值。

在此推杆和摩擦条件下，较大的密度先验质量对应较小的推动位移；SF3D 固定质量下改变质心和惯性也改变了动态结果。SPAR3D 的成本更高同时伴随更多凸组件和不同几何，耗时同时受到组件数和几何形状影响。初次 `run01` 的推杆按初始位置布置，SPAR3D 放置后偏移导致 3 组推杆均未接触，这三组标记为无效推动并保留记录。`run05` 按固定等待后的包围盒布置推杆，9/9 推动试验发生接触，但当时没有验证推动前稳定。

结果覆盖一个物体类别、三个几何来源和三组物性先验。进一步比较可结合真实质量、材料与摩擦测量，并验证生成资产相对参考的姿态。

自动化验证在 `asset2sim-physics` 环境执行 `python -m pytest -q tests/test_dynamics.py tests/test_physics_batch.py tests/test_physics.py tests/test_collision.py tests/test_geometry_prepare.py`，43 项通过，覆盖解析盒子物性、非水密拒绝、固定碰撞网格、落体时间、推杆接触、缺失资产记录，以及重复计时和失败计数。既有模型环境此前执行 `python -m pytest -q --ignore=tests/test_dynamics.py --ignore=tests/test_physics.py --ignore=tests/test_physics_batch.py`，59 项通过。
