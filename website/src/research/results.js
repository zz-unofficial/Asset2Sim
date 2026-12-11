import { browserTranslator } from '../research/language';
const t = browserTranslator();
const section = document.querySelector('.gen-results');
const base = section.dataset.base;
const viewer = section.querySelector('#result-viewer');
const image = section.querySelector('#input-image');
const state = section.querySelector('#model-state');
const cases = {
  metal:{label:t("Chrome stool", "镀铬圆凳"),group:'abo6',view:'012'}, wood:{label:t("Wood tables", "嵌套木桌"),group:'abo6',view:'012'},
  ceramic:{label:t("Ceramic vase", "陶瓷花瓶"),group:'abo6',view:'012'}, plastic:{label:t("Shredder", "碎纸机"),group:'abo6',view:'012'},
  leather:{label:t("Leather chair", "皮椅"),group:'abo6',view:'012'}, fabric:{label:t("Fabric chair", "布椅"),group:'abo6',view:'012'},
  basket:{label:t("Open basket", "开口篮"),group:'gso32',view:'002'}, bottle:{label:t("Bottle", "瓶子"),group:'gso32',view:'008'},
  dinosaur:{label:t("Dinosaur", "恐龙"),group:'gso32',view:'012'}
};
const models = {sf3d:'SF3D',spar3d:'SPAR3D',trellis2:'TRELLIS.2'};
let object = 'metal', model = 'sf3d';
function showModel() {
  const item=cases[object], src=`${base}/research/${item.group}/${object}/${model}.glb`;
  if (viewer.getAttribute('src')!==src) {state.textContent=t("Loading 3D model…", "正在加载三维模型…");viewer.style.visibility='hidden';viewer.setAttribute('src',src);}
  viewer.setAttribute('alt',`${models[model]} reconstruction of ${item.label}`);
  section.querySelector('#model-name').textContent=models[model];
  section.querySelector('#object-name').textContent=item.label;
  section.querySelector('#case-meta').innerHTML=`${item.group.toUpperCase()} · ${t('view','视角')} ${item.view}<br>${t('Same input for all three models','三个模型使用相同输入')}`;
  section.querySelector('.explorer-top .index').textContent=`${String(Object.keys(cases).indexOf(object)+1).padStart(2,'0')} — 09`;
  image.src=`${base}/research/${item.group}/${object}/input.png`;image.alt=`Input image of ${item.label}`;
  section.querySelectorAll('[data-model]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.model===model)));
  section.querySelectorAll('[data-case]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.case===object)));
}
section.querySelectorAll('[data-case]').forEach(button=>button.addEventListener('click',()=>{object=button.dataset.case;showModel()}));
section.querySelectorAll('[data-model]').forEach(button=>button.addEventListener('click',()=>{model=button.dataset.model;showModel()}));
viewer.addEventListener('load',()=>{viewer.style.visibility='visible';state.textContent=t("3D model ready", "三维模型已就绪")});
viewer.addEventListener('error',()=>{viewer.style.visibility='visible';state.textContent=t("Unable to load this model. Please try again.", "模型加载失败，请重试。")});

const data=JSON.parse(section.querySelector('#research-metrics').textContent);
const metrics=[
 ['generation_chamfer_l1','Chamfer-L1 ↓',t("Geometry · lower is better", "几何 · 越低越好")],
 ['generation_fscore@0.02','F-score @ 2% ↑',t("Geometry · higher is better", "几何 · 越高越好")],
 ['texture_novel_lpips','LPIPS ↓',t("Flat RGB · novel views · lower is better", "平面 RGB · 新视角 · 越低越好")],
 ['generation_hausdorff95','HD95 ↓',t("Geometry · lower is better", "几何 · 越低越好")],
 ['generation_fscore@0.01','F-score @ 1% ↑',t("Geometry · higher is better", "几何 · 越高越好")],
 ['generation_fscore@0.05','F-score @ 5% ↑',t("Geometry · higher is better", "几何 · 越高越好")],
 ['texture_novel_mask_iou',t("Silhouette IoU ↑", "轮廓 IoU ↑"),t("Novel views · higher is better", "新视角 · 越高越好")],
 ['texture_novel_psnr','PSNR ↑',t("Flat RGB · dB · higher is better", "平面 RGB · dB · 越高越好")],
 ['texture_novel_ssim','SSIM ↑',t("Flat RGB · higher is better", "平面 RGB · 越高越好")],
 ['texture_novel_lpips_union_crop',t("Cropped LPIPS ↓", "裁剪 LPIPS ↓"),t("Flat RGB · foreground crop · lower is better", "平面 RGB · 前景裁剪 · 越低越好")],
 ['texture_novel_psnr_foreground',t("Foreground PSNR ↑", "前景 PSNR ↑"),t("Flat RGB · dB · higher is better", "平面 RGB · dB · 越高越好")],
 ['pbr_novel_lpips','PBR LPIPS ↓',t("Fixed HDRI · lower is better", "固定 HDRI · 越低越好")],
 ['pbr_novel_psnr','PBR PSNR ↑',t("Fixed HDRI · dB · higher is better", "固定 HDRI · dB · 越高越好")],
 ['pbr_novel_ssim','PBR SSIM ↑',t("Fixed HDRI · higher is better", "固定 HDRI · 越高越好")],
 ['pbr_novel_lpips_union_crop',t("PBR cropped LPIPS ↓", "PBR 裁剪 LPIPS ↓"),t("Fixed HDRI · foreground crop · lower is better", "固定 HDRI · 前景裁剪 · 越低越好")],
 ['pbr_novel_psnr_foreground',t("PBR foreground PSNR ↑", "PBR 前景 PSNR ↑"),t("Fixed HDRI · dB · higher is better", "固定 HDRI · dB · 越高越好")]
];
const format=value=>value===''||value==null?'—':Number(value).toFixed(5);
let selectedDataset='GSO32';
const carousel=section.querySelector('#metric-chart');
const previous=section.querySelector('#metric-prev'), next=section.querySelector('#metric-next');
function navState(){previous.disabled=carousel.scrollLeft<2;next.disabled=carousel.scrollLeft+carousel.clientWidth>=carousel.scrollWidth-2}
function scrollMetric(direction){const card=carousel.querySelector('.metric-card');if(card)carousel.scrollBy({left:direction*(card.getBoundingClientRect().width+14),behavior:'smooth'});}
previous.addEventListener('click',()=>scrollMetric(-1));next.addEventListener('click',()=>scrollMetric(1));carousel.addEventListener('scroll',navState,{passive:true});window.addEventListener('resize',navState);
function node(tag,cls,text){const el=document.createElement(tag);if(cls)el.className=cls;if(text!==undefined)el.textContent=text;return el}
function activeMetrics(){return metrics.filter(([key])=>selectedDataset==='ABO6'||!key.startsWith('pbr_'))}
function render(){
 const set=data[selectedDataset], available=activeMetrics();
 section.querySelectorAll('[data-dataset]').forEach(button=>button.setAttribute('aria-pressed',String(button.dataset.dataset===selectedDataset)));
 carousel.replaceChildren();
 const summary=section.querySelector('#summary-table');summary.replaceChildren();
 for(const [key,title,description] of available){
  const rows=Object.keys(models).map(m=>set.medians.find(r=>r.model===m&&r.metric===key));
  if(rows.some(r=>!r||r.median===''))continue;
  const values=rows.map(r=>Number(r.median));const max=Math.max(...values)*1.1||1;const best=title.includes('↓')?Math.min(...values):Math.max(...values);
  const card=node('article','metric-card');card.append(node('h3','',title),node('p','metric-context',description));
  rows.forEach((r,i)=>{const stat=node('div','model-stat'),label=node('div','stat-label');label.append(node('span','',models[r.model]),node('strong','',format(r.median)));const track=node('div','bar-track'),fill=node('div','bar-fill');fill.style.width=`${values[i]/max*100}%`;fill.style.background=values[i]===best?'#315d42':'#b8c5ba';track.append(fill);stat.append(label,track);card.append(stat)});
  const axis=node('div','axis');axis.append(node('span','','0'),node('span','',format(max)));card.append(axis);carousel.append(card);
  const tr=node('tr');[title,`${rows[0].n_valid_objects} / ${rows[0].n_planned_objects}`,...rows.map(r=>format(r.median))].forEach(v=>tr.append(node('td','',v)));summary.append(tr);
 }
 const table=section.querySelector('#object-table');table.replaceChildren();const thead=node('thead'),header=node('tr');[t("Object", "对象"),t("Model", "模型"),...available.map(([,title])=>title)].forEach(v=>header.append(node('th','',v)));thead.append(header);table.append(thead);const tbody=node('tbody');[...set.objects].sort((a,b)=>a.object_id.localeCompare(b.object_id)||a.model.localeCompare(b.model)).forEach(r=>{const tr=node('tr');[r.object_id,models[r.model],...available.map(([key])=>format(r[key]))].forEach(v=>tr.append(node('td','',v)));tbody.append(tr)});table.append(tbody);

 carousel.scrollLeft=0;requestAnimationFrame(navState);
}
section.querySelectorAll('[data-dataset]').forEach(button=>button.addEventListener('click',()=>{selectedDataset=button.dataset.dataset;render()}));
render();
