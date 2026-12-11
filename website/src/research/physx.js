import { browserTranslator } from '../research/language';
const t = browserTranslator();
const partLabelsZh = {
  "Cup": "杯子",
  "Mallet": "木槌",
  "Cabinet": "柜子",
  "Folding Chair": "折叠椅",
  "Bed": "床",
  "Table with Tablecloth": "带桌布的桌子",
  "Bottle": "瓶子",
  "Bowl": "碗",
  "Frypan": "平底锅",
  "Kniznica": "书架",
  "T-shirt on Mannequin Stand": "人体模型展示架上的 T 恤",
  "Furniture – Table": "家具 · 桌子",
  "Tabletop": "桌面",
  "Front Left Leg": "前左腿",
  "Front Right Leg": "前右腿",
  "Back Left Leg": "后左腿",
  "Back Right Leg": "后右腿",
  "Cup Body": "杯身",
  "Handle": "把手",
  "Mallet Head": "锤头",
  "Mallet Handle": "锤柄",
  "Left Door": "左门",
  "Cabinet Body": "柜体",
  "Right Door": "右门",
  "Seat": "椅面",
  "Base Body": "底架",
  "Frame": "框架",
  "Pillow": "枕头",
  "Mattress": "床垫",
  "Blanket": "毯子",
  "Tablecloth+desktop": "桌布和桌面",
  "Board": "板",
  "Body": "瓶身",
  "Neck": "瓶颈",
  "Lid": "瓶盖",
  "Container": "容器主体",
  "Bottom": "底部",
  "Handle Grip": "握柄",
  "Pan Body": "锅身",
  "Rivet (Single)": "单个铆钉",
  "Rivets (Pair)": "一对铆钉",
  "Main Frame": "主框架",
  "Bottom Shelf": "底层搁板",
  "Middle Shelf": "中层搁板",
  "Top Shelf": "顶层搁板",
  "T-shirt": "T 恤",
  "Mannequin Stand Pole and Base": "展示架立杆和底座",
  "Mannequin Torso": "人体模型躯干",
  "Wood (MDF or Solid Wood)": "木材（中密度纤维板或实木）",
  "Wood (Solid Wood)": "实木",
  "Ceramic": "陶瓷",
  "Steel": "钢",
  "Wood": "木材",
  "Wood (MDF or Plywood)": "木材（中密度纤维板或胶合板）",
  "Plastic": "塑料",
  "Cotton": "棉",
  "Foam and Fabric": "泡沫与织物",
  "Fabric": "织物",
  "Cotton Fabric+Wood": "棉织物与木材",
  "Glass": "玻璃",
  "Plastic (Heat-resistant, e.g., Bakelite or Silicone)": "耐热塑料（如电木或硅胶）",
  "Cast Iron / Aluminum with Non-stick Coating": "带不粘涂层的铸铁或铝",
  "Stainless Steel": "不锈钢",
  "Cotton Fabric": "棉织物",
  "Fiberglass": "玻璃纤维"
};
const localizePart = value => t(value, partLabelsZh[value] ?? value);
const section=document.querySelector('.physx-section');
const base=section.dataset.base;
const cases=JSON.parse(section.querySelector('#physx-cases').textContent);
const names={gso_box_v004:t("Box", "盒子"),gso_mug_v005:t("Mug", "马克杯"),gso_hammer_v003:t("Hammer", "锤子"),partnet_microwave_7236:t("Microwave", "微波炉"),partnet_foldingchair_100526:t("Folding chair", "折叠椅"),epfl_Lr_bottom_edge_0629:t("Cloth 01", "布料 01"),epfl_Lr_top_edge_2_0656:t("Cloth 02", "布料 02"),gso_bottle_v008:t("Bottle", "瓶子"),gso_bowl_v008:t("Bowl", "碗"),innerscene_frypan_v008:t("Frying pan", "平底锅"),partnet_safe_101619:t("Safe", "保险柜"),epfl_tshirt_Ll_back_0376:t("T-shirt", "T 恤")};
const labels={rigid:t("Rigid", "刚体"),articulated:t("Articulated", "铰接物体"),deformable:t("Deformable", "柔性物体")};
// Observations distinguish semantics and shape from file-level export checks.
const reviews={
 gso_hammer_v003:{ok:true,items:[['ok',t("Mallet head and handle identified; strongest geometry match among the evaluated cases.", "识别出锤头和手柄，在这些案例中与参考几何最接近。")]]},
 gso_box_v004:{ok:false,items:[['error',t("Identified as Furniture – Table, with a tabletop and four legs; category and part structure were incorrect before decoding.", "被识别为带桌面和四条腿的桌子，类别和部件结构在解码前就已出错。")]]},
 gso_mug_v005:{ok:false,items:[['ok',t("Cup Body and Handle identified.", "识别出杯身和把手。")],['error',t("The cup opening is closed, the handle is distorted, and an extra rod-like structure appears.", "杯口封闭、把手变形，还生成了多余的杆状结构。")]]},
 partnet_microwave_7236:{ok:false,items:[['error',t("Identified as a wooden Cabinet / Furniture with two doors and two revolute joints; the reference is a microwave with one movable revolute joint.", "被识别为带双门和两个转动关节的木柜。参考微波炉只有一个可动转动关节。")]]},
 partnet_foldingchair_100526:{ok:false,items:[['ok',t("Identified as a folding chair, with Seat and Base Body.", "识别出折叠椅的椅面和椅架。")],['error',t("Reconstructed shape differs substantially from the reference (F-score @ 2%: 9.8%).", "与参考几何差异明显（F-score @ 2% 为 9.8%）。")]]},
 epfl_Lr_bottom_edge_0629:{ok:false,items:[['error',t("Cloth input identified as a Bed with frame, pillow, mattress and blanket before decoding.", "解码前被识别为带床架、枕头、床垫和毯子的床。")],['error',t("The original export contains degenerate mesh faces.", "原始导出含退化网格面。")]]},
 epfl_Lr_top_edge_2_0656:{ok:false,items:[['error',t("Cloth input identified as Table with Tablecloth, with Tablecloth+desktop and Board; all groups are fixed.", "被识别为带桌布的桌子，生成桌布与桌面以及一块板，所有部件组均固定。")],['error',t("The deformable export branch was not activated.", "未启用柔性资产导出。")]]},
 gso_bottle_v008:{ok:true,items:[['ok',t("Bottle body, neck and lid identified.", "识别出瓶身、瓶颈和瓶盖。")]]},
 gso_bowl_v008:{ok:true,items:[['ok',t("Bowl and base identified.", "识别出碗身和底座。")]]},
 innerscene_frypan_v008:{ok:true,items:[['ok',t("Frying pan body, handle and rivets identified; all four parts decoded.", "识别出锅身、手柄和铆钉，四个部件均完成解码。")]]},
 partnet_safe_101619:{ok:false,items:[['error',t("Identified as a bookshelf; no articulated joint was exported.", "被识别为书架，导出结果没有铰接关节。")],['error',t("Two degenerate triangles were found in the exported mesh.", "导出的网格含两个退化三角面。")]]},
 epfl_tshirt_Ll_back_0376:{ok:false,items:[['ok',t("T-shirt identified.", "识别出 T 恤。")],['error',t("A mannequin torso and display stand were also generated; no deformable structure was exported.", "同时生成了人体模型躯干和展示架，未导出柔性结构。")]]}

};
const viewer=section.querySelector('#physx-viewer'),state=section.querySelector('#physx-state');
function selectCase(id){
 const item=cases.find(c=>c.id===id);if(!item)return;
 section.querySelector('#physx-box-comparison').hidden=id!=='gso_box_v004';
 const src=`${base}/research/physx/${id}/prediction.glb`;
 if(viewer.getAttribute('src')!==src){viewer.style.visibility='hidden';state.textContent=t("Loading 3D asset…", "正在加载三维资产…");viewer.setAttribute('src',src)}
 viewer.setAttribute('alt',`PhysX-Omni decoded parts for ${names[id]}`);
 section.querySelector('#physx-image').src=`${base}/research/physx/${id}/input.png`;
 section.querySelector('#physx-image').alt=`Input image for ${names[id]}`;
 section.querySelector('#physx-category').textContent=labels[item.category];
 section.querySelector('#physx-case-name').textContent=names[id];
 section.querySelector('#physx-dataset').textContent=item.dataset==='innerscene_cc0'?'Innerscene · CC0':item.dataset;
 section.querySelector('#physx-predicted-name').textContent=id==='gso_box_v004' ? `${localizePart(item.predicted_name)} · ${localizePart("Furniture – Table")}` : localizePart(item.predicted_name);
 section.querySelector('#physx-part-count').textContent=t(`${item.decoded} decoded parts`, `已解码 ${item.decoded} 个部件`);
 const parts=section.querySelector('#physx-parts');parts.replaceChildren();item.part_names.forEach((name,i)=>{const row=document.createElement('li'),part=document.createElement('span'),material=document.createElement('span');part.className='part-name';part.textContent=localizePart(name);material.className='part-material';material.textContent=localizePart(item.materials[i]);row.append(part,material);parts.append(row)});
 const propertyTable=section.querySelector('#physx-property-table');propertyTable.replaceChildren();item.part_names.forEach((name,i)=>{const row=document.createElement('tr'),props=item.properties[i]||{}; const young=props.young!==undefined&&props.young!==''?(Number(props.young)/1e9).toLocaleString('en-US',{maximumFractionDigits:4}):'—';[localizePart(name),localizePart(item.materials[i]),props.density||'—',young,props.poisson||'—'].forEach(value=>{const cell=document.createElement('td');cell.textContent=value;row.append(cell)});propertyTable.append(row)});
 const review=section.querySelector('#physx-review');review.replaceChildren();for(const [kind,text] of reviews[id].items){const line=document.createElement('p');line.className=`physx-review-line ${kind}`;const icon=document.createElement('span');icon.className='physx-review-icon';icon.textContent=kind==='ok'?'✓':'×';icon.setAttribute('aria-label',kind==='ok'?t("Consistent: ", "一致："):t("Issue: ", "问题："));const content=document.createElement('span');content.textContent=text;line.append(icon,content);review.append(line)}
 section.querySelectorAll('[data-physx]').forEach(button=>{const review=reviews[button.dataset.physx];button.setAttribute('aria-pressed',String(button.dataset.physx===id));button.classList.toggle('case-ok',review.ok);button.classList.toggle('case-error',!review.ok);});
}
section.querySelectorAll('[data-physx]').forEach(button=>button.addEventListener('click',()=>selectCase(button.dataset.physx)));
viewer.addEventListener('load',()=>{viewer.style.visibility='visible';state.textContent=t("3D asset ready", "三维资产已就绪")});
viewer.addEventListener('error',()=>{viewer.style.visibility='visible';state.textContent=t("Unable to load this 3D asset", "无法加载此三维资产")});
function makeNode(tag,cls,text){const n=document.createElement(tag);if(cls)n.className=cls;if(text!==undefined)n.textContent=text;return n}
function renderChart(id,key,scale,format,items){const container=section.querySelector(id);container.replaceChildren();const values=items.filter(item=>item[key]!==null);const best=key==='cd'?Math.min(...values.map(item=>item[key])):Math.max(...values.map(item=>item[key]));for(const item of items){const row=makeNode('div','physx-row');row.dataset.category=item.category;const header=makeNode('div','physx-row-label');header.append(makeNode('span','',names[item.id]),makeNode('strong','',item[key]===null?'N/A':format(item[key])));const track=makeNode('div','physx-bar'),fill=makeNode('div','physx-bar-fill');fill.style.width=`${item[key]===null?0:Math.min(100,item[key]/scale*100)}%`;fill.classList.toggle('is-best',item[key]!==null&&item[key]===best);track.append(fill);row.append(header,track);container.append(row)}}
function renderResults(){
 const items=cases;
 section.querySelector('#physx-stat-vlm').textContent=`${items.length} / ${items.length}`;
 const total=items.reduce((sum,item)=>sum+item.parts,0),decoded=items.reduce((sum,item)=>sum+item.decoded,0);
 section.querySelector('#physx-stat-parts').textContent=`${decoded} / ${total}`;
 section.querySelector('#physx-stat-issues').textContent=`${items.filter(item=>!reviews[item.id].ok).length} / ${items.length}`;
 section.querySelector('#physx-results-title').textContent=t(`${items.length} real inputs`, `${items.length} 个实际输入`);
 section.querySelector('#physx-table-caption').textContent=t(`All ${items.length} cases`, `全部 ${items.length} 个案例`);
 renderChart('#physx-cd-chart','cd',.12,v=>v.toFixed(4),items);
 renderChart('#physx-fs-chart','fscore',1,v=>`${(v*100).toFixed(1)}%`,items);
 const table=section.querySelector('#physx-table');table.replaceChildren();
 for(const item of items){const row=makeNode('tr');[names[item.id],labels[item.category],`${item.decoded} / ${item.parts}`,item.cd===null?'N/A':item.cd.toFixed(4),item.fscore===null?'N/A':`${(item.fscore*100).toFixed(1)}%`,reviews[item.id].items.map(([kind,text])=>`${kind==='ok'?'✓':'×'} ${text}`).join('  /  ')].forEach(value=>row.append(makeNode('td','',value)));table.append(row)}
 selectCase('gso_hammer_v003');
}
renderResults();

