// 使用 UTF-8 保存。编译命令：typst compile report.typ report.pdf
// 版式参照 https://github.com/CR200J1-A/NWPU_report_template 及其参考 PDF。
#let info = (
  title: "面向物理交互的原生三维资产：资产生成、局部编辑与机器人仿真验证",
  title-en: "Native 3D Assets for Physical Interaction: Asset Generation, Local Editing, and Validation in Robot Simulation",
  semester: "2026年秋季",
  members: (
    (name: "朱泽", id: "2024302089"),
    (name: "杨君亿", id: "2024304010"),
    (name: "陈建群", id: "2024303987"),
  ),
  course: "机器视觉与人工智能",
  course-code: "U08M11039.01",
  supervisor: "戴玉超",
  date: "2026年12月",
)

#let markup-export = sys.inputs.at("x-target", default: "pdf") != "pdf"
#set document(title: info.title, author: info.members.map(member => member.name)) if not markup-export
#set page(
  paper: "a4",
  margin: (left: 2.8cm, right: 2.8cm, top: 2.5cm, bottom: 2.5cm),
  numbering: none,
) if not markup-export
#show link: it => if markup-export { it.body } else { it }

#let body-size = 12pt * 72 / 72.27
#let baseline-step = 19.502pt
#let serif = ("Times New Roman", "SimSun")
#let sans = "SimHei"
#set text(
  font: serif,
  size: body-size,
  top-edge: 0.88em,
  bottom-edge: -0.12em,
  lang: "zh",
  region: "CN",
)
#set par(
  justify: true,
  first-line-indent: (amount: 2em, all: true),
  leading: baseline-step - body-size,
  spacing: baseline-step - body-size,
)
#set heading(numbering: "1.1.1", outlined: true)
#show heading.where(level: 1): set text(font: sans, size: 14pt, weight: "regular")
#show heading.where(level: 2): set text(font: sans, size: body-size, weight: "regular")
#show heading.where(level: 3): set text(font: sans, size: body-size, weight: "regular")
// 标题前后留白参照原 PDF；标题下接正文约为 27.23 pt 的基线距离。
#show heading.where(level: 1): set block(above: 30pt, below: 20.9pt)
#show heading.where(level: 2): set block(above: 24.3pt, below: 15.277pt)
#show heading.where(level: 3): set block(above: 24.3pt, below: 15.277pt)
#set outline(depth: 2)
#set figure(gap: 0.65em)
#show figure.caption: set text(size: 10.5pt)
#show figure.caption: set par(first-line-indent: 0pt, leading: 0.4em, spacing: 0pt)
#show figure: set block(above: 0.8em, below: 0.8em)
#set math.equation(numbering: "(1)")

// 封面
#align(center)[
  #set par(first-line-indent: 0pt, justify: false, spacing: 0pt, leading: 5pt)
  #let blue = rgb("#144a80")
  #v(1.25cm)
  #image("assets/university-logo.jpg", width: 4.35cm)
  #v(1cm)
  #let cn = info.title.split("：")
  #text(font: sans, size: 25pt, cn.first())
  #v(0.36cm)
  #text(font: sans, size: 18pt, cn.last())
  #v(0.65cm)
  #let en = info.title-en.split(": ")
  #text(size: 14pt, fill: rgb("#343b45"))[
    #en.first():\
    #en.last()
  ]
  #v(1.25cm)
  #set text(size: 13pt)
  #let label(s) = text(font: sans, fill: blue, s)
  #grid(
    columns: (2.7cm, 3.25cm, 3.25cm, 3.25cm),
    align: center + horizon,
    rows: 33pt,
    grid.hline(stroke: 0.75pt + blue),
    label[课　　程], grid.cell(colspan: 3)[#info.course　#info.course-code],
    label[指导教师], info.supervisor, label[学　　期], info.semester,
    grid.hline(stroke: 0.4pt + rgb("#adc1d3")),
    label[姓　　名], ..info.members.map(m => m.name),
    label[学　　号], ..info.members.map(m => m.id),
    grid.hline(stroke: 0.75pt + blue),
  )
  #v(1.25cm)
  #set text(size: 12pt)
  #let project(url) = link("https://" + url, text(fill: blue, url))
  #grid(
    columns: (auto, auto), column-gutter: 12pt, row-gutter: 7pt,
    align: (right, left),
    [*Code*], project("github.com/zz-unofficial/Asset2Sim"),
    [*Website*], project("zz-unofficial.github.io/Asset2Sim/"),
  )
  #v(1fr)
  #text(size: 14pt, info.date)
  #v(1cm)
]
#pagebreak()

// 摘要与目录使用大写罗马页码。
#set page(numbering: "I", number-align: center) if not markup-export
#counter(page).update(1)
#heading(outlined: false, numbering: none)[摘要]

随着三维生成技术的发展，三维资产的应用需求正由几何形态与外观重建逐步扩展至原生拓扑、语义部件及物理属性生成。面向机器人仿真交互任务，生成资产不仅需要具备良好的视觉保真度，还应保留合理的几何结构、碰撞边界和物理属性。本文围绕单图三维生成资产的物理可用性展开研究，结合 TRELLIS.2、PhysX-Omni 等代表性工作的技术路线，构建了从模型比较、物理仿真到局部结构修复的实践流程。

首先，我们基于 GSO 和 ABO 数据集，对 SF3D、SPAR3D 与 TRELLIS.2 进行统一评测，从几何精度、外观质量及网格拓扑等方面分析不同生成方法的特点。其次，利用 MuJoCo 和 LIBERO 构建物体接触与机器人操作实验，通过碰撞分解和物性参数配置的对照，分析 PhysX-Omni 生成资产的物理表示对操作结果的影响。在此基础上，进一步研究 PhysX-Omni 生成资产中的部件冗余和局部结构错误，提出一种基于多模型三维重建结果的免训练体素修复方法，通过独立几何见证、部件保护和留出验证筛选可修复区域，并利用重新解码和碰撞实验检验修复效果。

实验结果表明，TRELLIS.2 在统一对齐条件下具有较好的几何精度与新视角渲染质量，但仍存在碎片网格和开放边界等问题。在 LIBERO 碗体替换实验中，保持策略、场景及初始状态一致时，单凸包碰撞表示、逐部件凸分解以及进一步采用薄壳惯性配置的任务成功次数分别为 0/30、11/30 和 25/30，说明碰撞几何与物性参数均会显著影响机器人操作表现。在体素修复实验中，14 份预测中有 2 例成功完成局部结构修复，两例解码后的几何指标均得到改善。

研究表明，三维资产的视觉重建精度并不能充分代表其物理交互能力，几何结构、碰撞表示与物性配置均会影响最终操作结果。而上述模型存在单图信息不足、多模型判断分歧及跨对象泛化能力有限等问题。随着 Agent 驱动的三维建模和 Real2Sim2Real 技术发展，面向机器人任务的可编辑、可验证物理资产将成为构建可靠仿真环境的重要基础。

#par(first-line-indent: 0pt)[*关键词：*单图三维生成；原生三维资产；物理仿真；碰撞分解；机器人操作；体素修复]
#pagebreak()
#outline(title: [目录])
#pagebreak()

// 正文重新从阿拉伯数字 1 开始编号。
#set page(numbering: "1", number-align: center) if not markup-export
#counter(page).update(1)
// 各章从新的一页开始。
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  it
}
// 表格题注位于表格上方，图片题注默认位于下方。
#show figure.where(kind: table): set figure.caption(position: top)

= 引言

== 研究背景

单图三维生成旨在从单张图像中恢复物体的三维形状与表面外观。由于输入图像只能提供有限的可见信息，模型需要依据轮廓、纹理和学习到的形状先验，推断物体背面、内部结构及部件之间的连接关系。由于多种三维结构可能产生相近的投影，因此生成结果即使在视觉上与输入图像高度一致，也存在错误的几何结构。

随着三维生成技术逐步应用于机器人仿真，三维资产的用途也从静态展示扩展到抓取、搬运等操作。此时，资产不仅需要具备较高的视觉保真度，还需要保留满足任务要求的几何结构、部件关系和物理属性。例如，柜门需要具有独立的门板结构和合理的铰链连接，容器需要保留真实的开口与内部空间，刚体还需要具有合理的质量分布和惯性参数。这些因素共同决定了生成资产能否被正确编辑、驱动和用于物理交互。

近年来，相关研究开始从不同层面解决上述问题。SPAR3D \[1\] 通过引入中间点云表示提供生成前的局部形状编辑能力；TRELLIS.2 \[5\] 等工作探索原生几何与材质的联合生成；PhysX-Omni \[2\] 则进一步将部件结构、材料属性和关节关系纳入生成目标。这些方法表明，三维生成正从单纯恢复物体外观，逐步转向生成具有结构信息和物理属性的原生资产。然而，从生成结果到实际仿真仍涉及网格解码、碰撞体构建和物性配置等多个环节，各环节的近似与误差都会改变最终的交互表现。

因此，本文围绕单图三维生成资产的可编辑性与物理仿真可用性展开研究，沿着生成模型比较、几何与碰撞表示分析、机器人交互验证以及局部结构修复的技术路线，研究不同环节的误差如何影响最终操作表现，并探索利用多模型几何证据改善生成资产局部结构的可行性。

== 研究问题

本文将三维生成模型、几何网格、碰撞组件与机器人交互联系起来，围绕生成资产的几何质量、物理可用性及结构修复，重点研究以下问题：

1. *不同单图三维生成方法的性能有何差异？* 在统一输入和评测条件下，比较不同模型在几何精度、外观质量、网格拓扑及生成效率方面的表现，分析其适用场景与局限。

2. *几何与物理表示如何影响资产的交互能力？* 通过碰撞分解、物性参数配置及受控接触实验，分析几何结构、碰撞近似和质量分布对物体接触行为及机器人操作结果的影响。

3. *生成资产中的结构错误如何定位与修复？* 以 PhysX-Omni 为研究对象，追踪部件描述、体素表示与最终网格之间的结构变化，分析生成阶段出现的典型错误，并探索利用多模型三维重建结果进行局部体素修复的可行性。

4. *局部结构修复能否改善最终物理交互表现？* 通过修复前后的几何评测、碰撞构建和接触实验，检验局部修复能否保留至最终网格，以及几何改善能否进一步转化为接触和运动行为的改善。

本文首先在有参考网格的数据上比较不同单图生成模型，再通过受控接触实验和机器人操作分析几何与物理表示的影响，最后针对 PhysX-Omni 的结构缺陷开展定位、修复及交互验证，形成从生成质量评估到物理可用性分析与改进的完整研究流程。

#figure(
  image("assets/figures/project-overview.png", width: 85%),
  caption: [从单张碗图像到 LIBERO 机器人操作。],
) <fig-bowl-image-to-interaction>

= 技术进展与路线对比

== 技术路线

=== 前馈三平面与快速水密网格

*SF3D（Stable Fast 3D）* \[3\] 延续了 LRM 的前馈重建思路。它用 DINOv2 提取图像特征，通过 Transformer 预测三平面特征场，再用可微四面体网格提取输出带
UV 展开和基础 PBR 贴图的网格，同时加入去光照与材质估计分支以减少阴影残留。

这条路线推理快，闭合网格也便于计算体积。但从正面观察薄物体时，背面深度很难判断。模型可能高估厚度，还可能把开放薄片闭合成实体。

从三平面特征提取表面时，模型需要在图像没有直接约束的区域推断物体边界。对于正面轮廓近似的书本和厚盒子，厚度预测即使相差很大，输入视角下的渲染仍可能接近。因此，我们同时观察侧面轮廓和三维表面距离，并在物理实验中继续追踪体积偏差如何传到质量估计。

#figure(
  image("assets/figures/papers/sf3d-fig3-overview.png", width: 100%),
  caption: [SF3D 重建流程。引自文献 \[3\] 图 3。],
)

=== 中间点云表示与部件语义编辑

纯前馈网络缺少可控的中间几何接口，局部形状一旦失真就很难定向修改。近期研究主要沿两条思路提升可编辑性。

第一条思路是暴露显式点云作为中间层。*SPAR3D（Stable Point-Aware 3D）* \[1\] 把生
成拆成两步：先用轻量点扩散模型采样 512 个彩色三维点，再结合图像特征做三平面
网格重建。引入点云先验改善背面和薄体的几何比例，同时也留出了直接修改点云的编辑入口。由于第二阶段会重新生成整个物体，编辑的影响可能扩散到其他部位。

第二条思路面向自然语言驱动的语义编辑。*Hunyuan3D-Buffalo* \[4\] 将三维生成、场景理解与指令编辑统一到同一框架，关注局部形状修改、材质替换和部件级一致性。语言指令降低了编辑门槛，但依赖语义与三维区域的精确对齐。

#figure(
  image("assets/figures/papers/spar3d-fig2-overview.png", width: 94%),
  caption: [SPAR3D 的点云引导重建。引自文献 \[1\] 图 2。],
)

=== 原生稀疏潜变量、拓扑控制与骨骼绑定

面对复杂孔洞、薄壁开放面和规范布线需求，传统等值面提取方法容易失真。以下三项代表工作分别从表示、拓扑和动画驱动切入。

*TRELLIS.2* \[5\] 用 O-Voxel 表达稀疏表面，联合生成几何和基于物理的渲染材质，即 PBR 材质。这种表示能保留开口和薄壁，也对后续网格清理提出了更高要求。

*Meshy T2* \[6\] 主攻原生网格拓扑控制，通过流匹配生成更规整的网格布线，减少后处理减面和重拓扑的损耗。*AniGen* \[7\] 面向角色动画，将形状、骨骼与蒙皮权重联合生成，减少先出网格再绑骨带来的形变穿模。但这两类方法均不输出物理参数。

#figure(
  image("assets/figures/papers/trellis2-fig3-o-voxel.png", width: 72%),
  caption: [TRELLIS.2 的 O-Voxel 表示。引自文献 \[5\] 图 3。],
)

=== 原生物理资产与场景级检验

物理仿真除了几何外观，还需要密度、质量惯量、关节运动学树和柔性本构参数。

*PhysX-Omni* \[2\] 用视觉语言模型（VLM）预测物体类别、部件、材料和连接关系，再结合原图与结构描述，逐部件生成体素。TRELLIS 解码器将体素转成网格和贴图，导出程序据此生成 URDF 和 MJCF。保存中间描述和体素，可以追查结构错误最早出现在哪一步。这条生成路线把两种判断联系起来。模型先决定一个物体由哪些部件组成，再决定每个部件占据什么空间。

在场景层面，*SceneSmith* \[8\] 将单体生成扩展到室内布局组织和可操作物体配置，并通过碰撞与静态稳定性检验评估场景的物理可行性。在底层物理引擎层面，*MuJoCo* \[9\] 默认以单凸包近似三角网格碰撞，带孔洞和凹腔的资产通常需经 *CoACD* \[10\] 拆分为多个凸组件后逐个加载。

#figure(
  image("assets/figures/papers/physx-omni-fig2-overview.png", width: 92%),
  caption: [PhysX-Omni 物理资产生成流程。引自文献 \[2\] 图 2。],
)

=== 智能体驱动的 Blender 程序化建模

三维资产的可编辑性也可以来自建模过程本身。智能体可将图像中的空间关系转写为 Blender Python 脚本，调用 Blender 执行建模与渲染，再根据渲染结果修订脚本。保留脚本后，用户可以单独调整物体的位置、朝向或尺度，并复现每次修改。

*HoloCode* \[11\] 将单图场景重建分为布局规划、几何构建和反馈修正三个阶段，分别由不同智能体完成场景布局、资产检索或生成，以及基于渲染结果的代码调整，实现多来源三维资产的组合与编辑。

*SceneWright* \[12\] 在已知相机参数的多视角条件下，评估编程智能体的场景重建能力。实验表明，空间结构精度的差异比外观差异更显著。这也说明，可仿真资产不仅需要保证场景布局准确，还需关注内部碰撞几何与接触行为。

#figure(
  image("assets/figures/papers/HoloCode_overview.png", width: 92%),
  caption: [HoloCode 智能体驱动的程序化建模流程。引自文献 \[11\] 图 2。],
)

== 代表性方法对比

@tab-survey-methods 按三维表示、编辑接口和物理输出比较各条路线。

#figure(
  {
    set text(size: 8.5pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.15fr, 1.15fr, 1.05fr, 1.0fr, 1.15fr, 1.2fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 3pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*方法*], [*三维表示*], [*拓扑与材质*], [*编辑接口*], [*物理输出*], [*主要局限*]
      ),
      table.hline(stroke: 0.5pt),
      [SF3D], [三平面 + DMTet], [水密 / 基础 PBR], [无], [无], [薄体增厚、闭合开放面],
      [SPAR3D], [点云 + 三平面], [闭合 / 纹理贴图], [512 点云], [无], [非局部形变漂移],
      [TRELLIS.2], [O-Voxel + 流匹配], [开放拓扑 / 高清 PBR], [稀疏潜变量], [无], [导出碎片与非流形边多],
      [Hunyuan3D-Buffalo], [统一理解—生成空间], [高保真几何与材质], [语义指令], [无], [缺力学与碰撞约束],
      [Meshy T2], [流匹配原生网格], [规范布线 / 可控拓扑], [拓扑级], [无], [无物理仿真参数],
      [AniGen], [形状—骨骼—蒙皮], [可动画网格 + 权重], [骨骼层级], [动画驱动], [非刚柔接触动力学],
      [PhysX-Omni], [VLM + 64³ RLE + TRELLIS], [逐部件网格与贴图], [部件清单], [刚/铰/柔 + MJCF], [解码前文本偏置、单凸包],
      [SceneSmith], [场景图 + 单体资产], [室内组合场景], [布局重排], [碰撞与稳定性], [受限于单体资产质量],
      [HoloCode], [Blender 脚本], [检索或生成网格], [脚本参数], [场景位姿与尺度], [部件编辑依赖对象划分],
      [CoACD + MuJoCo], [凸组件 + 物理引擎], [需清理或预处理], [组件替换], [刚/铰/柔仿真], [参数与惯性口径敏感],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [三维生成与编辑方法的表示、接口和物理输出],
) <tab-survey-methods>

= 评测数据与实验配置

== 本文实验选型

我们选择 SF3D 作为快速重建基线，用 SPAR3D 检验点云编辑，用 TRELLIS.2 考察复杂表面和材质重建，再用 PhysX-Omni 研究部件与物性如何影响机器人操作。

前三种模型使用同一份图像清单，便于逐对象比较。PhysX-Omni 的输出还包含关节和物性，我们另选具有相应结构信息的样本，检查这些字段能否传入仿真。在修复实验中，根据前三种模型生成的网格提供核对部件形状的依据，在参考网格修复完成后进行评分。

== 测试数据集与指标定义

我们使用 GSO \[13\] 和 OmniObject3D \[14\] 比较重建几何与外观，使用 ABO \[15\] 评估材质表现，并用程序化模型检查孔洞与薄壁。铰接与柔性样本分别来自 PartNet-Mobility \[16\] 和 EPFL 无纹理可变形表面数据集 \[17\]。长柄平底锅取自 #link("https://www.innerscene.com/tools/library/3d-parts/frying-pan-fe1cb069")[Innerscene 模型库]。各组数据的规模和用途见 @tab-datasets。

真实扫描数据保留了日常物体的材质和形状差异，但很难单独改变一个几何因素。程序化样本补足了这一点。我们事先知道三孔板应有几个贯通孔、嵌套壳应有几层表面，也能依据圆环的解析几何判断球探针是否应当接触。这样，模型漏掉结构与碰撞近似引入的误差就可以分别测量。

#figure(
  {
    set text(size: 8.8pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.15fr, 1.55fr, 0.95fr, 1.45fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 3pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header([*数据集*], [*数据来源*], [*样本规模*], [*主要评测维度*]),
      table.hline(stroke: 0.5pt),
      [开发测试集], [程序化盒/杯/环/支架 + 官方例], [4 对象 8 视角 + 4 例], [碰撞消融、编辑与抓取],
      [公开论文子集], [GSO 24 + OmniObject3D 24], [48 对象], [论文对标与评测纠偏],
      [GSO 基准集], [GSO 8 类（8 对象含双视角）], [32 对象 40 输入], [三模型几何、外观与成本],
      [ABO 材质集], [ABO 6 类材质原始 GLB], [6 对象 6 输入], [Flat RGB 与 PBR 渲染],
      [受控拓扑集], [8 种程序化孔洞/薄片/嵌套体], [8 对象], [亏格、闭合偏置与盲区],
      [PhysX-Omni 集合], [GSO/Innerscene + PartNet + EPFL], [12 主例 + 4 独立例], [三类别复现、迁移与修复],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [实验数据、样本量与评测任务],
) <tab-datasets>

我们按三角面面积在预测和参考表面分别采样。生成基准每侧采样 20,000 点，PhysX-Omni 静态评测每侧采样 10,000 点。Chamfer-L1 距离衡量平均偏差，F-score 衡量阈值内的表面匹配程度，HD95 反映较大的局部误差。

#[
  #set math.equation(numbering: none)
$ "CD"_(L_1)(P, R) = 1/2 ( 1/(|P|) sum_(p in P) min_(r in R) norm(p - r)_2 + 1/(|R|) sum_(r in R) min_(p in P) norm(r - p)_2 ) $ <eq-cd>

$ "FS"@tau(P, R) = (2 dot "Prec"@tau dot "Rec"@tau) / ("Prec"@tau + "Rec"@tau), quad "HD"_(95)(P, R) = max( Q_(0.95)(d_(P -> R)), Q_(0.95)(d_(R -> P)) ) $ <eq-fs>
]

精确率统计预测表面中靠近参考的点，召回率统计参考表面中被预测覆盖的点。距离阈值取物体最长边的 1%、2% 和 5%。下文用 CD 表示平均表面距离，FS 表示 F-score。图像评测分别汇总输入视角和其余 15 个视角，用 PSNR、SSIM 和 LPIPS 衡量外观差异，用 IoU 衡量轮廓重合度。

== 评测口径中的常见误差与修正

我们沿着配准、相机和材质三条线复核了评测流程。

*尺度与配准。* 早期的单向 ICP 会缩小预测网格来降低最近邻误差，薄物体受影响尤其明显。正式评测将两侧最长边归一化，再固定尺度做刚体配准。较宽的距离阈值容易让多个模型同时得到满分，因此主表采用更严格的表面匹配阈值。

*相机与朝向。* SF3D 和 SPAR3D 的条件相机位于水平面，直接套用参考图的仰角会引入额外倾斜。旋转还会改变轴对齐包围盒的尺寸。我们分别报告模型声明或假设姿态下的表现，以及通过旋转搜索和刚体 ICP 对齐后的形状误差。

两条评测路径回答不同的问题。保留输出姿态可以观察资产按既定坐标约定导入场景后的偏差。对齐时则只根据表面位置选择旋转和平移，再检查外观。对近似对称的物体，几何上贴合的方向仍可能把正面的纹理转到背面，因此我们同时保留两组结果。

*材质与贴图。* 参考模型的基础色系数会压暗纹理。我们分别评测无光照贴图和固定环境光下的 PBR 渲染。核查源贴图时还发现早期服务器输出存在条纹。我们用相同输入和权重重新生成两组基线资产，并据此更新外观排名。

#figure(
  image("assets/figures/experiments/texture-review.png", width: 90%),
  caption: [源贴图核查。上排 SF3D，下排 SPAR3D。各列依次为输入图、异常贴图和重跑贴图。],
) <fig-texture-review>

= 单图三维生成基准比较

我们在相同输入下比较三种模型，再通过更换视角、更换随机种子和受控实验检查结果的稳定性。

== GSO 与 ABO 定量结果

@tab-main-gen 按对象汇总刚体对齐后的结果。同一对象的多个输入先取均值，再计算对象间中位数。TRELLIS.2 的几何评分使用原生网格，外观评分使用带贴图的导出网格。

#figure(
  {
    set text(size: 8.8pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (0.7fr, 1.0fr, 0.9fr, 0.9fr, 0.85fr, 0.95fr, 0.9fr, 0.95fr, 0.95fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*数据*], [*模型*], [*生成 CD↓*], [*FS\@2%↑*], [*HD95↓*], [*新视角 LPIPS↓*], [*新视角 IoU↑*], [*Flat PSNR↑*], [*PBR LPIPS↓*]
      ),
      table.hline(stroke: 0.5pt),
      [GSO], [SF3D], [0.03068], [0.45916], [0.10139], [0.10685], [0.79694], [20.64], [—],
      [GSO], [SPAR3D], [0.02228], [0.57544], [0.07530], [0.13622], [0.78611], [19.98], [—],
      [GSO], [TRELLIS.2], [*0.01542*], [*0.72131*], [*0.03523*], [*0.07779*], [*0.88529*], [*21.65*], [—],
      table.hline(stroke: 0.3pt),
      [ABO], [SF3D], [0.02205], [0.57931], [0.08390], [0.16611], [0.62223], [14.82], [0.14485],
      [ABO], [SPAR3D], [0.02599], [0.54065], [0.09681], [0.17250], [0.60973], [14.61], [0.15473],
      [ABO], [TRELLIS.2], [*0.01363*], [*0.80753*], [*0.03201*], [*0.08357*], [*0.80597*], [*18.43*], [*0.07439*],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [GSO 与 ABO 的几何和渲染指标，按对象取中位数],
) <tab-main-gen>

*TRELLIS.2 在 GSO 上的对齐几何和新视角贴图表现最好。* 在 32 个对象上，其 FS\@2% 中位数为 72.1%，比 SF3D 和 SPAR3D 分别高 26.2 和 14.6 个百分点。对象级配对分析显示，CD 和贴图 LPIPS 的差值在 95% 置信区间内均支持这一优势。ABO 仅有 6 个对象，贴图优势仍然可见，几何和 PBR 感知误差的差值区间则跨过零。

SPAR3D 的几何优势集中在规则薄体上。在 OmniObject3D 子集中，SPAR3D 的 CD 在全部 16 本书上均低于 SF3D，在其余 8 个对象中仅有 1 个更低。回到 GSO，两个模型的配对 CD 差异仍有不确定性，SF3D 的贴图误差更低。

输出朝向会改变模型排名。在 GSO 上，TRELLIS.2 按假设的 20° 仰角评测时，CD 中位数为 0.0862，刚体对齐后降至 0.0154。两种条件下它分别排在三种模型的末位和首位。@tab-topo-cost 进一步比较了导出网格与运行成本。

#figure(
  {
    set text(size: 8.8pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (0.75fr, 1.0fr, 0.9fr, 0.95fr, 0.95fr, 0.95fr, 1.15fr, 0.9fr, 0.95fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*数据*], [*模型*], [*面数*], [*合并分量*], [*边界边*], [*非流形边*], [*设备*], [*推理/s*], [*峰值显存/MiB*]
      ),
      table.hline(stroke: 0.5pt),
      [GSO], [SF3D], [26,464], [1.00], [0.00], [0.00], [RTX 5060], [0.585], [5,219],
      [GSO], [SPAR3D], [31,008], [1.00], [0.00], [0.00], [RTX 5060], [8.934], [4,778],
      [GSO], [TRELLIS.2], [96,484], [69.25], [1,918.75], [66.50], [A100], [17.404], [2,685],
      table.hline(stroke: 0.3pt),
      [ABO], [SF3D], [25,418], [1.00], [0.00], [0.00], [RTX 5060], [—], [—],
      [ABO], [SPAR3D], [30,662], [1.00], [0.00], [0.00], [RTX 5060], [—], [—],
      [ABO], [TRELLIS.2], [97,232], [451.00], [9,872.50], [149.50], [A100], [—], [—],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [合并顶点后的网格拓扑与 GSO 推理成本中位数],
) <tab-topo-cost>

*几何得分较高的模型也可能需要更多网格清理。* 合并重合顶点后，SF3D 和 SPAR3D 的典型输出为单一闭合体。TRELLIS.2 仍有较多碎片、开放边界和非流形边，离群碎片还会撑大包围盒，影响后续缩放。运行成本方面，总体来看 SF3D 推理最快，而 TRELLIS.2 所需的计算资源最大。

#figure(
  image("assets/figures/experiments/fig2-generation-benchmark.png", width: 100%),
  caption: [各对象的几何误差与渲染质量分布。],
)

#figure(
  image("assets/figures/experiments/bottle-reconstruction-detail.png", width: 100%),
  caption: [瓶子重建对照。],
) <fig-bottle-detail>

#figure(
  image("assets/figures/experiments/fig2-generation-cases.png", width: 100%),
  caption: [同一输入下三种模型的重建结果。],
)

前面的单图实验中，TRELLIS.2 对物体表面的还原最为准确，导出网格却仍存在碎片和开放边界。为了进一步考察表面精度与网格闭合性的关系，我们选取两条建模路线进行对照。Agent + Skill 从已有网格出发，通过参数化建模重新构造物体；MV-TSDF 则利用多个视角的深度观测恢复物体表面。

@tab-input-geometry 分别列出两组实验中相同对象的几何指标。我们在这一子集上重新计算了三种单图模型的得分。多视角融合覆盖全部 32 个对象，沿用完整测试集上的 TRELLIS.2 结果作为参照。两组比较关注不同建模条件下的输出质量。

#figure(
  {
    set text(size: 9pt)
    set par(first-line-indent: 0pt)
    table(
      columns: (auto, 1fr, 1.2fr, auto, auto, auto),
      align: center + horizon,
      stroke: none,
      inset: (x: 5pt, y: 4pt),
      table.hline(stroke: 0.8pt),
      table.header([*对象集*], [*方法*], [*输入*], [*CD-L1↓*], [*FS\@1%↑*], [*FS\@2%↑*]),
      table.hline(stroke: 0.5pt),
      [GSO16], [SF3D], [单张 RGB], [0.03734], [0.1465], [0.4153],
      [GSO16], [SPAR3D], [单张 RGB], [0.02871], [0.1631], [0.4246],
      [GSO16], [TRELLIS.2], [单张 RGB], [0.01211], [0.4574], [0.8791],
      [GSO16], [Agent + Skill], [参考网格], [0.01727], [0.4242], [0.8093],
      table.hline(stroke: 0.35pt),
      [GSO32], [TRELLIS.2], [单张 RGB], [0.01542], [0.4084], [0.7213],
      [GSO32], [MV-TSDF], [26 视角 RGB-D], [0.00524], [0.9482], [1.0000],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [单图生成、参数化重建与多视角融合的对象级几何指标中位数],
) <tab-input-geometry>

*参数化重建能稳定生成闭合网格，但对不同物体的形状还原能力存在差异。* Agent + Skill 以参考网格为输入，为全部 16 个对象生成了水密网格及相应的 CoACD 碰撞组件。按对象比较，Agent + Skill 的 FS\@2% 在 6 个对象上高于 TRELLIS.2，在其余 10 个对象上低于后者。两者的中位数分别为 80.9% 和 87.9%。这表明，即使建模时可以直接利用参考几何，重新构造出的闭合表面仍可能偏离原有形状。

*多视角深度融合提高了表面精度，但仍会留下开放边界。* 我们从每个参考网格渲染 26 个已标定的 RGB-D 视角，利用截断符号距离场融合各视角的深度信息，再将颜色投影到重建表面。采用更严格的 1% 距离阈值时，MV-TSDF 在全部 32 个对象上的 F-score 均高于单图输入的 TRELLIS.2。然而，这些带纹理的重建网格中仅有 8 个水密。局部缺口可能只影响少量表面采样点，却足以使网格无法围成封闭体积。各对象的重建结果可在 #link("https://zz-unofficial.github.io/Asset2Sim/")[项目网站] 中交互查看。

#figure(
  {
    set par(first-line-indent: 0pt)
    set text(size: 9.5pt)
    let sheet = "assets/figures/experiments/gso32-mv-tsdf-page1.png"
    let strip(row) = layout(size => {
      let w = size.width
      block(width: w, height: w * 216 / 1024, clip: true)[
        #place(top + left, dy: -w * (row * 256 + 35) / 1024, image(sheet, width: w, height: 2 * w))
      ]
    })
    grid(
      columns: (1fr, 1fr, 1fr, 1fr),
      align: center,
      row-gutter: 3pt,
      [参考网格], [MV-TSDF], [参考网格], [MV-TSDF],
      grid.cell(colspan: 4, strip(1)),
      grid.cell(colspan: 4, strip(2)),
    )
  },
  caption: [MV-TSDF 重建与参考网格对照。],
) <fig-tsdf-pairs>

两组结果从不同方向说明了表面距离指标的局限。闭合网格可能存在形状偏差，高度贴合参考表面的网格也可能缺少局部连接。为区分输入信息不足与模型自身的结构偏差，下面的实验继续回到单图重建条件，分别考察输入视角、随机采样和物体拓扑对结果的影响。

== 视角变化、随机性与受控拓扑测试

在 8 个双视角对象上，输入方向切换 180° 后，SPAR3D 的导出网格 CD 绝对变化中位数最小，为 0.00181。TRELLIS.2 和 SF3D 分别为 0.00272 和 0.00352。新视角贴图误差的波动也以 SPAR3D 最小。

我们又对 SPAR3D 的 8 个对象各运行 3 个随机种子。FS\@2% 的对象内极差中位数为 3.0 个百分点，文件架达到 11.1 个百分点。重复同一种子能复现点云和顶点集合，但种子间的细微排名会随表面采样方式改变。

我们进一步用八种已知结构检验 SF3D 和 SPAR3D。@tab-d2 选取了能区分表面相似度与拓扑正确性的典型案例。

#figure(
  {
    set text(size: 8.8pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.1fr, 1.05fr, 1.15fr, 1.15fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 3pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header([*受控结构*], [*参考拓扑*], [*SF3D 结果*], [*SPAR3D 结果*]),
      table.hline(stroke: 0.5pt),
      [三孔板], [3 个通孔], [3 孔，孔 IoU 0.897], [3 孔，孔 IoU 0.866],
      [窄缝块], [1 条通缝], [1 缝，孔 IoU 0.180], [1 缝，孔 IoU 0.154],
      [波纹布条], [开放曲面], [闭合，轮廓 IoU 0.331], [闭合，轮廓 IoU 0.314],
      [嵌套壳], [内外双层], [仅外层，轮廓 IoU 0.992], [仅外层，轮廓 IoU 0.973],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [典型结构的拓扑与新视角投影重合度],
) <tab-d2>

两种模型都恢复了清晰可见的圆孔。窄缝的孔数也正确，换个视角却能看出缝宽和位置偏差。两者还会把开放薄片闭合，并漏掉嵌套壳的内层。仅凭外轮廓很难发现这些错误。

这些现象提示我们，物体表面各处对任务的影响并不均等。窄缝只占很小一部分面积，在整体距离中权重很低，却可能决定工具能否穿过。下一步我们把检测位置放到孔心、孔壁和外缘，直接观察几何偏差是否改变接触。

#figure(
  box(width: 80%,
    grid(
      columns: (auto, 1fr, 1fr, 1fr),
      align: center + horizon,
      [], [参考网格], [SF3D], [SPAR3D],
      [三孔板],
      image("assets/figures/experiments/plate-reference.png", width: 100%),
      image("assets/figures/experiments/plate-sf3d.png", width: 100%),
      image("assets/figures/experiments/plate-spar3d.png", width: 100%),
      [窄缝块],
      image("assets/figures/experiments/slot-reference.png", width: 100%),
      image("assets/figures/experiments/slot-sf3d.png", width: 100%),
      image("assets/figures/experiments/slot-spar3d.png", width: 100%),
    ),
  ),
  kind: image,
  caption: [同视角下的圆孔与窄缝重建对照。],
) <fig-topology-pairs>

= 网格物理适配、碰撞分解与交互验证

== 网格准备与 UV 接缝处理

计算体积和惯量前，首先要确认网格是否闭合。我们发现，一些外观完整的资产按顶点索引检查时会分裂成数百个连通分量。

主要原因是 UV 展开在纹理接缝处复制了顶点。我们保留视觉网格的纹理，在物理副本中合并重合顶点。两种模型生成的卷尺都恢复为单一水密网格。对相互接触的独立部件，仍需逐件检查合并结果。

== 单凸包与 CoACD 碰撞对照

单凸包会跨过凹腔，甚至封住整个孔洞。我们用标准圆环比较单凸包和三档 CoACD 凸分解，分别检查静态接触与运动中的探针能否通过。@tab-collision-ablation 汇总了不同分解精度下的误判和计算成本。静态测试覆盖 648 个位置，动态测试包含 24 条轨迹。末列统计默认缓冲下的接触。

静态实验在每个位置独立比较球体与参考圆环的几何交叠和引擎接触记录。动态实验沿预定轨迹逐步驱动球体，观察它最终穿过还是被挡住。两项实验使用相同的参考结构，前者定位误判发生的位置，后者检验这些误判是否足以改变运动结果。

#figure(
  {
    set text(size: 8.8pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (0.95fr, 0.7fr, 0.8fr, 0.9fr, 0.85fr, 0.85fr, 0.95fr, 1.2fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*碰撞方案*], [*组件数*], [*构建/s*], [*表面距/mm*], [*误报 / 漏检*], [*误报率*], [*轨迹一致*], [*活跃 / 非活跃接触*]
      ),
      table.hline(stroke: 0.5pt),
      [单凸包], [1], [0.001], [3.93], [64 / 0], [10.29%], [9 / 24], [102 / 2],
      [CoACD (0.10)], [7], [1.08], [2.48], [13 / 0], [2.09%], [*24 / 24*], [43 / 13],
      [CoACD (0.05)], [12], [1.26], [2.54], [*0 / 0*], [*0.00%*], [21 / 24], [39 / 4],
      [CoACD (0.02)], [16], [1.35], [2.73], [*0 / 0*], [*0.00%*], [21 / 24], [39 / 4],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [圆环碰撞分解成本、静态误判与动态通行结果],
) <tab-collision-ablation>

*静态接触和动态通行给出了不同的最优方案。* 单凸包产生 64 次静态误报，动态判断仅 9/24 与参考一致。CoACD 阈值为 0.05 时，静态误报和漏检均降为零，仍有 3 条贴近孔壁的轨迹出现接触后通过的现象。阈值为 0.10 时虽有 13 次误报，动态结果却全部与参考一致。关闭接触缓冲后，接触记录数量发生变化，通行判断保持一致。

三种来源的盒、杯、环和支架均完成碰撞构建与加载。生成盒和圆环的参考姿态尚未核准，杯和支架缺少接触标签。离线对齐发现，盒子的额外漏检集中在探针完全埋入物体的位置。综合组件数量和孔洞保留效果，后续实验采用 CoACD 阈值 0.05。

== 物性先验与刚体动力学实验

为分辨形状与物性的影响，我们固定碰撞分解方式，比较包围盒惯量、网格积分惯量和按统一密度推算质量三种方案。@tab-dynamics 汇总了不同来源盒体的放置和推动结果。

前两组保持总质量相同，分别用包围盒和实际网格估计质量分布，可以观察质心和惯量对稳定性的影响。第三组固定密度，让体积差异传到总质量。我们依次观察落体后的姿态、静置时的支撑和受推后的位移，避免把推杆到达前的自行倾倒计入推动效果。

#figure(
  {
    set text(size: 8.8pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (0.95fr, 1.25fr, 0.85fr, 0.85fr, 0.95fr, 0.9fr, 0.95fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 3pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*来源 (组件)*], [*物性方案*], [*质量/kg*], [*放置转角*], [*推动 X 位移*], [*末态稳定*], [*千步耗时/ms*]
      ),
      table.hline(stroke: 0.5pt),
      [参考网格 (1)], [包围盒 / 网格积分], [0.100], [0.0°], [8.93 cm], [是 / 是], [4.55 / 4.46],
      [参考网格 (1)], [密度先验], [1.800], [—], [1.58 cm], [是], [4.45],
      table.hline(stroke: 0.3pt),
      [SF3D (4)], [包围盒惯量], [0.100], [22.1°], [4.46 cm], [否], [5.81],
      [SF3D (4)], [网格积分惯量], [0.100], [—], [5.13 cm], [是], [5.93],
      [SF3D (4)], [密度先验], [0.922], [—], [2.52 cm], [是], [5.87],
      table.hline(stroke: 0.3pt),
      [SPAR3D (52)], [包围盒惯量], [0.100], [75.3°], [4.82 cm], [是], [10.77],
      [SPAR3D (52)], [网格积分惯量], [0.100], [—], [4.80 cm], [是], [11.27],
      [SPAR3D (52)], [密度先验], [0.656], [—], [3.33 cm], [是], [11.25],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [不同惯量与密度设置下的盒体放置和推动结果],
) <tab-dynamics>

在相同密度下，SF3D 和 SPAR3D 的重建体积分别为参考盒体的 51.2% 和 36.4%。推算质量随之降低，两者的推动距离都超过参考盒体。固定质量后，改用网格积分惯量使 SF3D 盒体的推动末态由失稳转为稳定。SPAR3D 盒体在推杆接近前就已倾倒，因此后续测试先等待物体稳定，再按实际位置布设推杆。

== SPAR3D 点云局部编辑与探针测试

我们固定 SPAR3D 的输入、权重和随机种子，只改动中间点云，观察形状变化能否传到接触行为。

*局部移动会影响未编辑区域。* 拉伸一侧点云后，圆环和杯子未编辑区域的平均表面距离分别为 2.00 mm 和 3.57 mm，均超过各自重复采样误差的两倍。等待物体稳定后再推动，四组试验中三组有效。编辑后的杯子持续失稳，推杆未启动。

*缩小内孔改变了探针的通行结果。* 我们将内圈点云半径缩至原来的 65%，重建网格的中心间隙由 49.05 mm 降至 39.26 mm，约为原来的 80%。据此选取半径 44 mm 的球探针，编辑前 3/3 通过，编辑后 3/3 受阻。对照网格表面检查时，缩孔组仍有 6/161 个位置出现额外碰撞。

#block(width: 100%, breakable: false)[
  #set align(center)
  #figure(
    image("assets/figures/experiments/ring-mesh-and-collision-detail.png", width: 82%),
    caption: [圆环缩孔前后的表面网格与凸碰撞组件。],
  )

  #figure(
    image("assets/figures/experiments/ring-probe-detail.png", width: 80%),
    caption: [同一球探针在缩孔前通过，缩孔后受阻。],
  )
]

== 机械臂抓取与浏览器端交互仿真

为在真实操作任务中检验生成资产，我们用 UR5e 和 Robotiq 2F-85 执行相同的接近、闭合、抬升与释放动作，靠双指接触和摩擦夹持自由物体。

固定抓取先留出一段时间让物体自由沉降，随后按预设位置闭爪。我们同时检查双侧指垫的法向力、物体离桌高度和保持阶段的接触情况。结合物体在闭爪前的轨迹，可以区分夹爪没有对准、夹持后滑脱和抬起后无法保持等不同失败。

参考盒体和 SF3D 盒体均连续三次抓取成功。SPAR3D 盒体虽然能放进夹爪开口，却在接近前倾倒并滑出抓取区域，三次均失败。抓取能否成功，还取决于物体在桌面上能否保持预定姿态。

我们还实现了桌面键盘控制、资产切换和浏览器端实时交互。在新图片测试中，SF3D 生成的椅子完成了夹持、移动和释放。浏览器端则用参考盒体验证了同一套操作流程。

#figure(
  image("assets/figures/experiments/fig4-ur5e-grasp-sequence.png", width: 100%),
  caption: [机械臂接近、夹持并抬升 SF3D 盒体。],
)

= PhysX-Omni 物理资产复现、迁移与错误分析

== 三类别资产复现与导出检查

我们在刚体、铰接和柔性资产上复现了 PhysX-Omni 的部件预测、网格解码和物理导出流程。

三类资产的验收条件各有侧重。刚体需要有效的碰撞几何及可用于动力学计算的质量和惯量。铰接资产还要检查哪些部件能够相对运动，关节数量与连接方式是否符合参考结构。柔性资产则要核实导出文件是否真正建立了可变形单元。我们将这些检查与整体几何得分并列，便于发现外形接近但功能缺失的案例。

12 个案例均完成推理和解码，8 个通过原始静态审计。刚体、铰接和柔性资产的通过数分别为 6/6、2/3 和 0/3。@tab-physx-12 列出了预测结构与几何得分。

#figure(
  {
    set text(size: 8.5pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.25fr, 0.65fr, 1.35fr, 1.1fr, 0.75fr, 0.75fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 4.5pt),
      table.hline(stroke: 0.8pt),
      table.header([*样本*], [*类别*], [*VLM 预测类别与部件*], [*静态审计*], [*CD-L1↓*], [*FS\@2%↑*]),
      table.hline(stroke: 0.5pt),
      [包装盒正面], [刚体], [四腿木桌], [通过], [0.0827], [31.0%],
      [马克杯], [刚体], [封口杯体与把手], [通过], [0.0747], [19.2%],
      [锤子], [刚体], [钢锤头 + 木锤柄], [通过], [*0.0124*], [*82.6%*],
      [瓶子], [刚体], [瓶身 + 瓶颈 + 瓶盖], [通过], [0.0229], [49.1%],
      [碗], [刚体], [木碗体 + 底座], [通过], [0.0349], [43.0%],
      [长柄平底锅], [刚体], [锅身 + 长柄 + 铆钉], [通过], [*0.0139*], [*79.4%*],
      table.hline(stroke: 0.3pt),
      [微波炉], [铰接], [双门木柜], [通过], [0.0717], [34.4%],
      [折叠椅], [铰接], [单铰链折叠椅], [通过], [0.0916], [9.8%],
      [保险柜], [铰接], [无门书架], [缺关节、退化面], [0.0476], [38.6%],
      table.hline(stroke: 0.3pt),
      [布料一], [柔性], [床架 + 枕/垫/毯], [退化面], [0.1023], [10.3%],
      [布料二], [柔性], [固定桌布与桌板], [缺柔性结构], [0.1122], [4.1%],
      [T 恤], [柔性], [T-shirt + 支架 + 躯干], [缺柔性结构], [—], [—],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [PhysX-Omni 的部件预测、静态审计与几何精度],
) <tab-physx-12>

在本组样本中，PhysX-Omni 对刚体的部件划分和物理导出表现最稳定。六个刚体均通过静态审计，其中锤子和长柄平底锅的几何精度最高，F-score 在 2% 距离阈值下分别达到 82.6% 和 79.4%。从 @fig-physx-rigid 可以看出，模型较好地保留了锤头与锤柄、锅身与长柄的相对位置。瓶子和碗的整体几何精度相对较低，但模型仍区分了瓶身、瓶颈与瓶盖，以及碗体与底座。

#figure(
  {
    set par(first-line-indent: 0pt)
    set text(size: 9.5pt)
    let view(name, angle: 0deg) = rotate(angle, image("assets/figures/experiments/physx-" + name + ".png", width: 100%))
    grid(
      columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr),
      align: center + horizon,
      column-gutter: 3pt,
      row-gutter: 2pt,
      [], [*锤子*], [*长柄锅*], [*瓶子*], [*碗*], [*折叠椅*],
      [输入], view("hammer-input"), view("pan-input"), view("bottle-input"), view("bowl-input"), view("chair-input"),
      [视图一], view("hammer-000"), view("pan-001"), view("bottle-000", angle: -90deg), view("bowl-001"), view("chair-000", angle: -90deg),
      [视图二], view("hammer-001"), view("pan-000"), view("bottle-002", angle: 90deg), view("bowl-000", angle: 90deg), view("chair-003"),
    )
  },
  kind: image,
  caption: [PhysX-Omni 的输入图像与双视角重建结果],
) <fig-physx-rigid>

铰接资产的结果体现了几何还原与运动功能之间的差异。折叠椅与参考表面的吻合度较低，但模型生成的单铰链能够驱动椅架折叠和复位。微波炉也导出了可运动的关节，但模型将其识别为双门柜，改变了原有的开合方式。柔性资产的主要困难在于生成可用于形变计算的结构。在实验的三例中，一例因退化面未通过检查，另外两例缺少柔性单元。

综合来看，静态审计能够检验导出文件是否具备相应的仿真结构，几何指标则衡量生成表面与参考形状的吻合程度。要判断这些结构能否支持预期操作，还需在交互中检验关节运动、接触位置和受力响应。

URDF 使用占位质量和惯量，MJCF 则由引擎根据预测密度和碰撞几何推算。我们复核了 12 例的多视角渲染，其中 11 例可比较尺寸比例，只有长柄锅具备米制尺寸参考。由于设备受限原因，我们尚未完整实现官方 Qwen 评分及完整动态评分。

== 物理驱动与 LIBERO 零样本抓取迁移

我们用机械臂驱动生成资产，检查关节和接触是否生效。我们首先尝试机械臂通过固定轨迹与生成的物理资产进行交互。例如，折叠椅沿生成的单铰链折起并放回；瓶子的碰倒和侧推以及推动柜门绕铰链打开，见@fig-chair-bottle、@fig-cabinet-door。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.8em,
    align: horizon,
    image("assets/figures/experiments/fig5-folding-chair-frame.png", width: 100%),
    image("assets/figures/experiments/fig5-bottle-frame.png", width: 100%),
  ),
  kind: image,
  caption: [左图为折叠椅的铰链运动，右图为瓶子侧推。],
) <fig-chair-bottle>

#figure(
  image("assets/figures/experiments/cabinet-door-motion.png", width: 100%),
  caption: [机械臂推动柜门绕铰链打开。],
) <fig-cabinet-door>

在固定轨迹交互实验的基础上，我们进一步考察预训练机器人策略对生成资产的零样本泛化能力。我们在 LIBERO-Goal 中用 PhysX-Omni 生成的物体替换原生物体，保持 Cosmos Policy \[18\] 参数冻结、场景其余部分和任务指令不变。

实验以原生碗为基准，在三个放置任务中比较生成碗的不同碰撞与惯性配置。每个任务使用相同的 10 个初始状态进行组间对照。另两项瓶子操作任务仅作定性展示。

#figure(
  {
    set text(size: 8.6pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.05fr, 0.95fr, 0.95fr, 1.2fr, 1.15fr, 0.95fr, 0.95fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*任务*], [*原生碗*], [*单凸包*], [*CoACD + 实心惯性*], [*CoACD + 薄壳惯性*], [*薄壳严格抓取*], [*薄壳深穿透*]
      ),
      table.hline(stroke: 0.5pt),
      [放盘子], [10 / 10], [0 / 10], [0 / 10], [7 / 10], [7 / 10], [4 / 10],
      [放炉灶], [10 / 10], [0 / 10], [4 / 10], [10 / 10], [8 / 10], [3 / 10],
      [放柜顶], [10 / 10], [0 / 10], [7 / 10], [8 / 10], [5 / 10], [8 / 10],
      table.hline(stroke: 0.5pt),
      [*合计*], [*30 / 30*], [*0 / 30*], [*11 / 30*], [*25 / 30*], [*20 / 30*], [*15 / 30*],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [LIBERO 各任务成功次数及薄壳组的抓取与穿透次数],
) <tab-libero-bowl>

如 @tab-libero-bowl 所示，原生碗的 30 次任务全部成功。替换为生成碗后，单凸包封住碗口，夹爪无法伸入，30 次任务均失败。采用 CoACD 凸分解保留碗腔后，策略成功完成 11 次任务。在此基础上，按薄壳模型重新估计质量、质心和转动惯量，成功次数进一步增至 25 次。

#figure(
  image("assets/figures/experiments/fig5-libero-bowl-frame.png", width: 90%),
  caption: [LIBERO 炉面放置任务。左为原生碗，右为生成碗。],
)

== 解码前失败定位与典型错误

上述实验说明，原网格保留内腔时，调整仿真配置就能恢复。但是对于生成后部件错误的资产，更换碰撞算法仍会沿用错误的结构。为了确定应当在哪一步干预，我们从最终网格往前追查，依次检查导出变换、体素编码和最初的部件描述。

我们逐阶段核对输入图、部件体素和导出网格。首轮输入图逐像素一致，全部部件的游程编码均能还原保存的体素。校正导出坐标轴后，抽查网格的顶点也一致。

*多余部件和封口在解码前已经出现。* VLM 依据原图和整体描述，采用游程编码（RLE）逐件预测体素，生成下一部件时没有直接读取此前的体素。不同部件因而可能占据相同空间。@tab-failure-mech 列出预测中可以直接观察到的结构问题。

同一包装盒的两个视角提供了一个对照。正面输入生成桌面和四条腿，侧面输入生成旅行包、提手与拉链。前者即使去掉桌腿也只剩一块薄板，后者的主体却已覆盖大部分目标表面。这说明同一个物体在不同视角下可能分别需要补全主体和删除冗余部件。能否局部修复，取决于去除错误部分后还留下多少有效结构。

#figure(
  {
    set text(size: 8.5pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.05fr, 1.35fr, 1.35fr, 1.25fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 4.5pt),
      table.hline(stroke: 0.8pt),
      table.header([*样本*], [*预测结构*], [*问题类型*], [*处理依据*]),
      table.hline(stroke: 0.5pt),
      [包装盒正面], [薄桌面与四条腿], [主体缺失], [检查剩余厚度],
      [包装盒侧面], [提手与拉链重叠主体], [冗余部件], [检查体素重叠],
      [保险柜], [无门书架], [关节缺失], [需补充开合视角],
      [T 恤], [衣物与支架固定连接], [分组错误], [检查柔性分组],
      [马克杯], [杯口被薄层覆盖], [局部封口], [检查下方空腔],
      [锤子与长柄锅], [细长手柄], [保留对照], [保护真实部件],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [解码前的部件结构与修复条件],
) <tab-failure-mech>

而保险柜的输入图仅露出门背，门外侧的把手和开关被遮挡。要恢复这类关节可能需要额外观测。

#figure(
  image("assets/figures/experiments/fig6-physx-failure-trace.png", width: 78%),
  caption: [解码错误图：从左至右为输入图、预测体素和解码网格。],
)

#figure(
  image("assets/figures/experiments/fig6-mug-voxel-sections.png", width: 93%),
  caption: [杯口封盖在解码前的体素切片中已可见。],
)

= PhysX-Omni 解码前体素修复与碰撞改进

== 基于二维轮廓的冗余部件识别及其局限

针对 PhysX-Omni 在解码前生成的多余部件，我们尝试用输入图像的前景轮廓核验预测体素。具体做法是将各部件分别投影到输入图像，统计投影区域中落在物体轮廓之外的面积比例。为减少边界误差，统计时排除轮廓附近的缓冲区。只有在改变投影参数后仍有较大比例落入背景的独立刚性部件，才列为删除候选。

我们先用锤子校验投影规则，再将同一规则用于长柄锅和包装盒的两个视角。每份输入测试 162 组旋转、缩放和平移组合。四份输入的前景掩码均与原图透明通道一致，但逐部件核验揭示了两类问题，见 @fig-silhouette-limits。

*投影偏差会使真实部件落入背景。* 数据集相机记录了参考模型的渲染视角，而生成体素时，视觉语言模型并未接收相机外参，可能导致预测体素的朝向与参考模型不一致。锤柄在原图中接近水平，投影后却接近竖直，所有测试组合下均有超过 80% 的锤柄投影落入背景。长柄锅的真实手柄也随投影角度变化而偏离轮廓。相反，包装盒正面预测中的一条虚假桌腿仅在小幅扰动下，背景占比就从 0% 变到 100%。

此外轮廓重合可能掩盖多余部件。在包装盒的另一视角下，未经扰动的整体投影与输入轮廓的交并比已达 0.873。模型额外生成的提手和拉链却可以落在盒身轮廓内。二维前景掩码只记录视线是否与物体相交，无法判断同一位置是否多出了一层结构。

#figure(
  grid(
    columns: (1fr, 1fr),
    gutter: 0.8em,
    align: horizon,
    image("assets/figures/experiments/fig6-hammer-project-yaw0.png", width: 100%),
    image("assets/figures/experiments/fig6-box007-project-yaw0.png", width: 100%),
  ),
  kind: image,
  caption: [部件投影与输入轮廓的对照。左为锤柄投影错位，右为包装盒轮廓内的多余部件。],
) <fig-silhouette-limits>

四份输入均未满足可靠删件的条件。实验止于投影验证阶段，未修改体素或重新解码。后续实验我们改用同一图像的多份三维重建结果，直接检验预测部件所在位置是否有相应的表面结构。

== 多源 3D 见证体素修复与逐部件 CoACD 碰撞

我们用 SF3D 和 SPAR3D 从同一张图片重建物体，有现成结果时再加入 TRELLIS.2。将这些用于核验体素的外部网格作为见证，以提供另一种形状估计，帮助判断哪些部件偏离了共同表面。

之所以选择多份见证，是因为根据前面的模型比较，薄体厚度可能被高估，离群底板也会改变物体的尺度。若只用其中一份网格判断，外部模型自己的错误就可能被带入修复过程。我们先检查各份网格对整体形状的判断是否接近，再检查局部修改能否得到其他网格的支持。

#figure(
  image("assets/figures/experiments/voxel-repair-workflow.png", width: 96%),
  caption: [用多模型重建表面核验和修复部件体素。],
) <fig-voxel-repair-workflow>

=== 多源见证对齐与体素修复规则

我们固定 VLM 输出，把每个部件的体素中心映射到统一坐标系。对网格索引 $v in {0, dots, 63}^3$，体素中心为 $x(v) = (v + 0.5) / 64 - 0.5$。

我们先将见证网格两两对齐，选出 F-score\@5% 均达到 0.70 的最大一致组。若无法唯一确定这一组，就保留原预测。

随后将预测体素与这组网格配准。我们分别用完整预测和最大部件确定姿态，将每种变换应用到所有部件，再选取整体表面匹配度更高的方案。根据配准后的证据，执行以下四种操作。

1. *原样放行：* 各见证均支持预测结构时，直接复用原网格。
2. *局部修复：* 比较删件、去除封盖及两者组合，按各见证中最低的得分增益选择方案。删件后须保留主体表面。去除封盖还要用未参与配准的见证检查凹腔，并确认探针能进入更深的位置。
3. *单刚体回退：* 整体替换须通过部件保护和留出验证。为避免误判厚度，各见证的厚长比 $e_(m,3)$ 还须满足下式。
   $ eta_3 = (max_(m) e_(m, 3)) / (min_(m) e_(m, 3)) <= 1.8 $ <eq-thickness>
4. *弃权：* 证据不足时保留原预测并记录原因。对铰接和柔性资产，检查运动组缺失和织物误分组。

=== 体素修复后的验证与评测

体素修复能否改善物理交互，取决于两点。首先，修复后的局部结构需要在网格解码过程中得到保留。其次，仿真中的碰撞体需要准确表达这些结构，使夹爪或探针能够接触到预期的表面。

对触发修复的样本，我们重新编号保留的部件，同步更新部件描述、分组关系和合并体素数组，并采用游程编码（RLE）重新写入各部件的体素坐标。回读编码并逐格核对后，使用与原始预测相同的输入图像和随机种子重新解码。

由于官方解码器先对所有部件联合采样，再分别生成网格，局部删件也可能改变保留部件的形状。因此，我们对修复前后的完整网格进行几何评测，并额外沿用原始网格的配准变换复算指标，检查几何得分的变化在多大程度上依赖重新对齐。

我们进行碰撞表示与接触对照实验：设置四种实验条件，通过以下三组比较区分碰撞表示与几何来源对接触行为的影响。

1. *碰撞分解的影响。* 保持原始网格不变，将每个部件的单凸包替换为多个凸组件，检验碰撞体能否保留网格已有的开口与凹腔。
2. *体素修复的影响。* 对原始网格和修复后重新解码的网格采用相同的 CoACD 设置，检验局部几何变化能否改善接触行为。
3. *直接重建的表现。* 对同一输入图像生成的 SF3D 网格也采用 CoACD，比较直接使用外部重建结果与保留部件结构进行修复的效果。

各组均将资产最长边归一化至 0.20 m，统一质量为 0.10 kg、摩擦系数为 0.5，并采用相同的惯性张量。对于容器，我们沿开口中心轴下移球形探针，记录首次接触时球心的高度及其进入容器的深度，并与参考网格比较。对于其他刚体，我们通过落体、静置和推杆实验考察放置稳定性与受推响应。

== 端到端实验结果

=== 覆盖与保护结果

@tab-voxel-coverage 按样本用途列出判断结果。两次改写分别来自马克杯和包装盒的新视角。见证列给出采纳的网格数与可用总数。

#figure(
  {
    set text(size: 8.3pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.35fr, 0.85fr, 0.95fr, 0.9fr, 0.6fr, 1.35fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 4pt),
      table.hline(stroke: 0.8pt),
      table.header([*样本*], [*用途*], [*结构*], [*判断*], [*见证*], [*依据或操作*]),
      table.hline(stroke: 0.5pt),
      [马克杯], [开发], [局部封口], [*局部修复*], [3 / 3], [移除封盖],
      [包装盒侧面], [换视角], [轮廓内假件], [*局部修复*], [2 / 2], [删除四个拉链],
      [碗], [保护对照], [结构保留], [*原样放行*], [3 / 3], [一致见证支撑],
      [包装盒正面], [开发], [缺失主体], [弃权], [2 / 3], [厚度极差 3.76× > 1.8],
      [锤子], [开发], [结构保留], [弃权], [0 / 3], [一致组不唯一],
      [长柄平底锅], [保护对照], [结构保留], [弃权], [0 / 2], [见证不一致],
      [瓶子], [保护对照], [结构保留], [弃权], [2 / 3], [静态审计，留瓶盖],
      [保险柜 / 微波炉 / T 恤], [越界审计], [关节 / 柔性], [弃权 × 3], [0], [缺关节 / 固定织物告警],
      [4 个独立 GSO 对象], [独立泛化], [未预设], [弃权 × 4], [0–2 / 2], [静态审计或反证不足],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [14 份预测的分诊结果与判断依据],
) <tab-voxel-coverage>

14 份预测来自 13 个对象。其中 2 份接受局部修复，1 份原样放行，11 份弃权。整件替换触发 0 次，独立新对象的改写率为 0/4。

我们还将见证一致性门槛从 0.70 降至 0.60 和 0.45，并测试由 SPAR3D 单独提出局部改动。复查的长柄锅、文件分隔架和烘焙纸盒均未产生新修复。以 SPAR3D 为配准锚或单独生成候选时，包装盒的四个冗余拉链也都被保留。

进一步检查发现，长柄锅在放宽门槛后仍有厚度分歧，文件分隔架的替换方案未获留出见证支持。烘焙纸盒虽然在整体形状上获得一致判断，局部区域却没有足够的删除依据。这些结果解释了为何降低整体相似度要求未能扩大修复范围。

=== 解码几何与 MuJoCo 接触结果

11 份刚体预测分别测试四种条件，执行和有效性见 @tab-contact-coverage。11 个无效条件中，10 个在推动前等待稳定超时，1 个未接触推杆。分诊组的三个有效结果包括两次局部修复和一次原样放行。

#figure(
  {
    set text(size: 9pt)
    set par(first-line-indent: 0pt)
    table(
      columns: (2.8fr, 1fr, 1fr, 1fr, 1fr, 1fr),
      align: center + horizon,
      stroke: none,
      inset: 4pt,
      table.hline(stroke: 0.8pt),
      table.header([*接触条件*], [*计划*], [*已执行*], [*有效*], [*无效*], [*跳过*]),
      table.hline(stroke: 0.5pt),
      [原始网格 + 单凸包], [11], [11], [7], [4], [0],
      [原始网格 + CoACD], [11], [11], [8], [3], [0],
      [SF3D + CoACD], [11], [11], [7], [4], [0],
      [分诊后网格 + CoACD], [11], [3], [3], [0], [8],
      table.hline(stroke: 0.5pt),
      [*合计*], [44], [36], [25], [11], [8],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [各接触条件的执行与有效样本数],
) <tab-contact-coverage>

@tab-end2end-repair 汇总可配对的三个样本。末两列对容器报告探针深度和接触高度误差，对包装盒报告放置倾角和推动距离。

#figure(
  {
    set text(size: 8.5pt)
    set par(first-line-indent: 0pt, leading: 0.45em)
    table(
      columns: (1.1fr, 1.15fr, 0.85fr, 0.9fr, 1.1fr, 1.1fr),
      align: center + horizon,
      stroke: none,
      inset: (x: 2.5pt, y: 5pt),
      table.hline(stroke: 0.8pt),
      table.header(
        [*样本与任务*], [*条件*], [*FS\@2%↑*], [*参考召回↑*], [*进入深度 / 倾角*], [*高度误差 / 推距*]
      ),
      table.hline(stroke: 0.5pt),
      [马克杯], [原始 + 单凸包], [0.2006], [0.2000], [0.0 mm], [145.0 mm],
      [马克杯], [原始 + CoACD], [0.2006], [0.2000], [0.0 mm], [146.0 mm],
      [马克杯], [SF3D + CoACD], [—], [—], [89.9 mm], [23.5 mm],
      [马克杯], [*修复 + CoACD*], [*0.2990*], [*0.2881*], [*181.0 mm*], [*50.5 mm*],
      table.hline(stroke: 0.3pt),
      [碗], [原始 + 单凸包], [0.4274], [0.3492], [0.0 mm], [76.0 mm],
      [碗], [*原始 + CoACD*], [0.4274], [0.3492], [*30.7 mm*], [*30.5 mm*],
      [碗], [SF3D + CoACD], [—], [—], [115.8 mm], [9.5 mm],
      table.hline(stroke: 0.3pt),
      [包装盒侧面], [原始 + 单凸包], [0.7678], [0.7474], [0.04°], [8.91 cm],
      [包装盒侧面], [原始 + CoACD], [0.7678], [0.7474], [0.04°], [8.82 cm],
      [包装盒侧面], [SF3D + CoACD], [—], [—], [80.20°], [6.53 cm],
      [包装盒侧面], [*修复 + CoACD*], [*0.8161*], [*0.8004*], [*0.38°*], [*8.77 cm*],
      table.hline(stroke: 0.8pt),
    )
  },
  kind: table,
  caption: [原始网格、外部重建与修复网格的几何和接触表现],
) <tab-end2end-repair>

#figure(
  image("assets/figures/experiments/fig7-voxel-repair-results.svg", width: 100%),
  caption: [左图比较网格 F-score\@2%，右图比较探针进入深度。],
)

重新配准后，马克杯与包装盒的 FS\@2% 分别提高 9.84 和 4.83 个百分点。沿用原始网格的配准变换并更换三个采样种子，马克杯的增益缩小到 0.6–1.2 个百分点，包装盒仍提高 4.4–4.6 个百分点。可见马克杯的几何得分对配准更敏感。包装盒删去了四个重叠的拉链部件，仍保留两组提手和旅行包类别。

#figure(
  grid(
    columns: (auto, 1fr, 1fr),
    column-gutter: 0.8em,
    align: center + horizon,
    [], [原始预测], [局部修复后],
    [杯体体素],
    image("assets/figures/experiments/mug-repair-before.webp", width: 82%),
    image("assets/figures/experiments/mug-repair-after.webp", width: 82%),
    [包装盒网格],
    image("assets/figures/experiments/box-repair-before.webp", width: 96%),
    image("assets/figures/experiments/box-repair-after.webp", width: 96%),
  ),
  kind: image,
  caption: [橙色标出移除的杯口封盖和冗余拉链。下排附拉链位置放大图。],
) <fig-repair-pairs>

*碰撞封口和几何封口需要不同的处理。* 碗仅更换碰撞分解就能让探针进入 30.7 mm。马克杯还需去除体素封盖，修复后探针进入 181.0 mm，超过参考深度 87.7 mm 的两倍。直接检查解码网格得到 183.5 mm，说明杯腔过深在碰撞分解前已经存在。SF3D 直出组的深度更接近参考。
同样使用 CoACD 时，修复后包装盒的放置倾角和推动距离更接近参考，但推动旋转角由 4.37° 降至 2.15°，偏离了参考值 4.11°。几何得分的提升只转化为部分运动指标的改善。

综合两组修复结果，解码前的局部修改能够保留到最终网格，并改变物体与外界的接触方式。并且判断修复是否有效，首先要区分原始网格的结构缺陷与碰撞近似引入的误差，再根据目标动作检验修复后的接触位置和运动响应。本轮实验验证了利用多模型几何证据消除部分局部冗余的可行性。

= 讨论与总结

== 实验结论总结

*不同生成路线在重建精度、可编辑性与计算成本之间各有取舍。* 在统一对齐的 GSO 评测中，TRELLIS.2 的表面精度和新视角贴图质量最高，SF3D 推理最快，SPAR3D 则通过中间点云提供了局部形状控制。模型的相对表现还受到对象构成和姿态对齐方式的影响。

*几何精度、拓扑完整性和交互能力需要分别评价。* 表面误差较小的网格仍可能存在开放边界，水密网格也可能丢失任务所需的局部结构；虽然局部形状变化对整体几何得分的影响有限，却可能改变物体能否夹持或转动。

*碰撞表示与惯性配置共同影响策略迁移。* 碰撞几何决定机械臂能够接触哪些表面，质量分布影响接触后的运动响应。仅调整资产的物理配置也能明显改变任务成功率。同时，静态接触判断、动态通行结果与任务完成率各自反映不同阶段的表现，评估时还需检查操作过程中的夹持稳定性与接触穿透。

*部件级生成使结构错误更容易定位，但自动修复仍受单图信息限制。* PhysX-Omni 的部分结构偏差在网格解码前已经形成，并会传递到碰撞与运动阶段。多模型三维核验能够识别部分局部冗余，但不同模型对遮挡区域的推断仍可能存在分歧。

== 研究展望与后续工作

以 GPT Astra 等具备代码生成、工具调用和多轮反馈能力的智能体为代表，三维建模正形成 Agent 驱动的自动化工作流。智能体能够自主调用 Blender、三维生成模型和物理引擎，完成场景构建、资产编辑与仿真验证，并根据反馈迭代修正。这意味着未来三维资产的生产可能不再依赖单一生成模型，而是由智能体根据任务自主组合不同的生成、建模和仿真工具。

与此同时，RialTo \[19\] 和 RoboSimGS \[20\] 等 Real2Sim2Real 工作正在推动真实场景重建、仿真训练与真实机器人部署的闭环。三维资产不再只是视觉上的数字副本，而是机器人理解环境、预测接触结果和学习操作策略的基础。这也凸显了我们研究方向的价值：视觉上逼真的资产，并不足够支持物理交互。几何结构、碰撞边界和物性参数的细微偏差，都可能影响机器人对环境的判断与操作结果。

因此，我们后续探索的将是把三维资产生成与物理验证进一步结合，利用任务反馈定位资产缺陷，并针对性地修正几何、碰撞和物性配置，最终建立从真实场景重建、可编辑资产生成到机器人交互验证的闭环。


#pagebreak(weak: true)
#heading(level: 1, numbering: none)[参考文献]

#{
  set par(first-line-indent: 0pt, hanging-indent: 2em, leading: 6pt, spacing: 5pt)
  set text(size: 10.5pt)
  [
    \[1\] Huang Z, Boss M, Vasishta A, et al. #link("https://arxiv.org/abs/2501.04689")[SPAR3D: Stable Point-Aware Reconstruction of 3D Objects from Single Images]\[EB/OL\]. arXiv:2501.04689, 2025\[2026-12-17\].

    \[2\] Cao Z, Liu Y, Li H, et al. #link("https://arxiv.org/abs/2605.21572")[PhysX-Omni: Unified Simulation-Ready Physical 3D Generation for Rigid, Deformable, and Articulated Objects]\[EB/OL\]. arXiv:2605.21572, 2026\[2026-12-17\].

    \[3\] Boss M, Huang Z, Vasishta A, et al. #link("https://arxiv.org/abs/2408.00653")[SF3D: Stable Fast 3D Mesh Reconstruction with UV-unwrapping and Illumination Disentanglement]\[EB/OL\]. arXiv:2408.00653, 2024\[2026-12-17\].

    \[4\] Ye J, Liu K, Wang G, et al. #link("https://arxiv.org/abs/2608.02711")[Hunyuan3D-Buffalo 1.0: A Unified Multimodal Model for Scalable 3D Generation, Understanding, and Editing]\[EB/OL\]. arXiv:2608.02711, 2026\[2026-12-17\].

    \[5\] Xiang J, Chen X, Xu S, et al. #link("https://arxiv.org/abs/2512.14692")[Native and Compact Structured Latents for 3D Generation]\[EB/OL\]. arXiv:2512.14692, 2025\[2026-12-17\].

    \[6\] Xu J, Liang R, Long Y, et al. #link("https://arxiv.org/abs/2607.28675")[Meshy T2: Fast Native Mesh Generation with Flow Matching]\[EB/OL\]. arXiv:2607.28675, 2026\[2026-12-17\].

    \[7\] Huang Y H, Zou Z X, He Y, et al. #link("https://arxiv.org/abs/2604.08746")[AniGen: Unified S³ Fields for Animatable 3D Asset Generation]\[EB/OL\]. arXiv:2604.08746, 2026\[2026-12-17\].

    \[8\] Pfaff N, Cohn T, Zakharov S, et al. #link("https://proceedings.mlr.press/v306/pfaff26a.html")[SceneSmith: Agentic Generation of Simulation-Ready Indoor Scenes]\[C\]//Proceedings of the 43rd International Conference on Machine Learning, 2026, 306: 98499–98567.

    \[9\] Todorov E, Erez T, Tassa Y. #link("https://doi.org/10.1109/IROS.2012.6386109")[MuJoCo: A Physics Engine for Model-Based Control]\[C\]//IEEE/RSJ International Conference on Intelligent Robots and Systems, 2012: 5026–5033.

    \[10\] Wei X, Liu M, Ling Z, et al. #link("https://doi.org/10.1145/3528223.3530103")[Approximate Convex Decomposition for 3D Meshes with Collision-Aware Concavity and Tree Search]\[J\]. ACM Transactions on Graphics, 2022, 41(4): 1–18.

    \[11\] Chen H, Lin C C, Zhao Y, et al. #link("https://arxiv.org/abs/2612.11499")[HoloCode: A Code-Centric Multi-Agent Framework for Image-to-3D Scene Generation]\[EB/OL\]. arXiv:2612.11499, 2026\[2026-12-17\].

    \[12\] Zhang Y, Chen H, Zhang Y, et al. #link("https://arxiv.org/abs/2611.40692")[SceneWright: Benchmarking Coding Agents on Multi-View Procedural 3D Modeling of Outdoor Scenes]\[EB/OL\]. arXiv:2611.40692, 2026\[2026-12-17\].

    \[13\] Downs L, Francis A, Koenig N, et al. #link("https://doi.org/10.1109/ICRA46639.2022.9811809")[Google Scanned Objects: A High-Quality Dataset of 3D Scanned Household Items]\[C\]//IEEE International Conference on Robotics and Automation, 2022: 2553–2560.

    \[14\] Wu T, Zhang J, Fu X, et al. #link("https://doi.org/10.1109/CVPR52729.2023.00084")[OmniObject3D: Large-Vocabulary 3D Object Dataset for Realistic Perception, Reconstruction and Generation]\[C\]//IEEE/CVF Conference on Computer Vision and Pattern Recognition, 2023: 803–814.

    \[15\] Collins J, Goel S, Deng K, et al. #link("https://doi.org/10.1109/CVPR52688.2022.02045")[ABO: Dataset and Benchmarks for Real-World 3D Object Understanding]\[C\]//IEEE/CVF Conference on Computer Vision and Pattern Recognition, 2022: 21126–21136.

    \[16\] Xiang F, Qin Y, Mo K, et al. #link("https://doi.org/10.1109/CVPR42600.2020.01111")[SAPIEN: A SimulAted Part-Based Interactive ENvironment]\[C\]//IEEE/CVF Conference on Computer Vision and Pattern Recognition, 2020: 11097–11107.

    \[17\] Bednařík J, Fua P, Salzmann M. #link("https://arxiv.org/abs/1803.08908")[Learning to Reconstruct Texture-less Deformable Surfaces from a Single View]\[EB/OL\]. arXiv:1803.08908, 2018\[2026-12-17\].

    \[18\] Kim M J, Gao Y, Lin T Y, et al. #link("https://arxiv.org/abs/2601.16163")[Cosmos Policy: Fine-Tuning Video Models for Visuomotor Control and Planning]\[EB/OL\]. arXiv:2601.16163, 2026\[2026-12-17\].

    \[19\] Torne M, Simeonov A, Li Z, et al. #link("https://arxiv.org/abs/2403.03949")[Reconciling Reality through Simulation: A Real-to-Sim-to-Real Approach for Robust Manipulation]\[EB/OL\]. arXiv:2403.03949, 2024\[2026-12-17\].

    \[20\] Zhao H, Zeng C, Zhuang L, et al. #link("https://arxiv.org/abs/2510.10637")[High-Fidelity Simulated Data Generation for Real-World Zero-Shot Robotic Manipulation Learning with Gaussian Splatting]\[EB/OL\]. arXiv:2510.10637, 2025\[2026-12-17\].
  ]
}

// 附录使用小写字母页码，标题不编号，与模板一致。
#pagebreak(weak: true)
#set page(numbering: "A", number-align: center) if not markup-export
#counter(page).update(1)
#heading(level: 1, numbering: none)[附录：实验环境与代码复现说明]

#heading(level: 2, numbering: none)[硬件与环境配置]

1. *本机工作站*：Intel Core Ultra 7 265K CPU、NVIDIA GeForce RTX 5060（8 GB VRAM）、Ununtu 24.04。运行 SF3D/SPAR3D（`asset2sim-sf3d` / `asset2sim-spar3d`，PyTorch 2.8.0 / CUDA 12.8）、Blender 4.2.0 Cycles 离线渲染、网格清理与 CoACD 1.0.14 碰撞分解、MuJoCo 3.3.5 仿真（`asset2sim-physics`）以及浏览器端 `@mujoco/mujoco` 4.0.1 WebAssembly 预览（Node 24）。
2. *GPU 服务器*：NVIDIA A100 40 GB TRELLIS.2 512 立方推理，PyTorch 2.6.0 / CUDA 12.4 ，PhysX-Omni Qwen2.5-VL-7B 与 TRELLIS-image-large 解码器，PyTorch 2.4.0 / CUDA 12.1。

#heading(level: 2, numbering: none)[核心代码模块与复现命令]

#{
  let repo = "https://github.com/zz-unofficial/Asset2Sim"
  let source(path, name) = link(repo + (if path.ends-with(".py") { "/blob/" } else { "/tree/" }) + "main/src/asset2sim/" + path, text(size: 9pt, name))
  set par(first-line-indent: 0pt, justify: false, leading: 3pt)
  set text(size: 10.5pt)
  [从 #link(repo)[#underline[Asset2Sim 仓库]] 根目录运行以下命令。数据路径与完整参数见 #link(repo + "/tree/main/docs/protocols")[#underline[实验协议]]。]
  v(4pt)
  table(
    columns: (auto, 8em, 1fr),
    align: (center, left, left),
    inset: (x: 5pt, y: 3.5pt),
    stroke: none,
    table.hline(stroke: 0.8pt),
    table.header([章节], [实验项目], [核心源码]),
    table.hline(stroke: 0.45pt),
    [#box[第 4 章]], [单图生成评测], [#source("experiments/benchmark.py", [benchmark.py])],
    [#box[第 5 章]], [碰撞与接触], [#source("geometry/prepare.py", [prepare.py])、#source("collision/build.py", [build.py])],
    [#box[第 5 章]], [点云编辑], [#source("generation/spar3d_edit.py", [spar3d_edit.py])、#source("simulation/ring_hole.py", [ring_hole.py])],
    [#box[第 5 章]], [机械臂交互], [#source("simulation/grasp/", [simulation/grasp/])、#link(repo + "/tree/main/website")[website/]],
    [#box[第 6 章]], [物理资产生成], [#source("experiments/physx_omni.py", [physx_omni.py])、#source("evaluation/physx_omni/", [evaluation/physx_omni/])],
    [#box[第 7 章]], [体素修复评测], [#source("experiments/physx_projection.py", [physx_projection.py])、#source("experiments/physx_voxel_audit.py", [physx_voxel_audit.py])、#source("simulation/physx_contact.py", [physx_contact.py])],
    table.hline(stroke: 0.8pt),
  )
  v(8pt)
  block(breakable: false, width: 100%)[
    #text(font: sans, size: 11pt)[复现命令]
    #v(4pt)
    #show raw: set text(size: 9pt)
    #grid(
      columns: (7em, 1fr),
      column-gutter: 6pt,
      row-gutter: 5pt,
      align: left + top,
      [单图生成评测], [`bash scripts/run_generation_benchmark.sh formal gso32_run01`],
      [碰撞与接触], [`asset2sim build-collision --condition C2` \
     `asset2sim physics-eval`],
      [点云编辑], [`python -m asset2sim.simulation.ring_hole`],
      [机械臂交互], [`asset2sim grasp-eval` \
     `asset2sim asset-interactive`],
      [物理资产生成], [`asset2sim physx-omni --decoder-cpu-offload`],
      [体素修复评测], [`python -m asset2sim.experiments.physx_voxel_full evaluate`],
    )
  ]
}
