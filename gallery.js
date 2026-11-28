const views = {
  library: {
    alt: 'PKU Learner 0.8.0 教学网界面：14 天截止提醒、目录分组课件与 PPTX 笔记支持',
    detail: '置顶常用课程，课件按目录折叠分组、支持 PPTX 生成笔记，14 天内考试与作业一键加入日历。',
  },
  search: {
    alt: '跨课程全文检索结果，展示笔记、语音转写与已提取课件的正文片段命中',
    detail: '输入知识点关键词，跨课程检索笔记、语音转写与课件正文，点击「定位查看」直达页码或段落并高亮。',
  },
  reader: {
    alt: '双栏对照阅读器：左侧 Markdown 笔记高亮匹配，右侧对照语音转写或课件',
    detail: 'PDF 讲义、课堂笔记与语音转写可左右双栏对照，支持应用内直接编辑保存 Markdown 与冲突草稿一键合并。',
  },
  review: {
    alt: '整门课 AI 复习问答面板，内置公式汇总、易错点对比与考前自测模板',
    detail: '围绕整门课多份资料发起 AI 复习问答，内置公式汇总与考前自测模板，答案引用可一键跳回原文。',
  },
  mobile: {
    alt: 'PKU Learner 0.9.0 手机端教学网界面：连接电脑资料库查看课程、14 天截止、全文搜索与笔记编辑',
    detail: '支持 Android APK、iOS IPA 与鸿蒙 PWA，配对电脑后即可在手机上浏览课件、PDF、成绩与笔记。',
  },
};

const links = document.querySelectorAll('.shot-switch a');
const image = document.getElementById('product-shot');
const full = document.getElementById('shot-full');
const original = document.getElementById('shot-original');
const description = document.getElementById('shot-description');

for (const link of links) {
  link.addEventListener('click', (event) => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    const view = views[link.dataset.shot];
    if (!view) return;
    event.preventDefault();
    for (const item of links) {
      item.classList.toggle('active', item === link);
      if (item === link) item.setAttribute('aria-current', 'true');
      else item.removeAttribute('aria-current');
    }
    image.src = link.href;
    image.alt = view.alt;
    original.href = full.href = link.href;
    full.setAttribute('aria-label', `查看${link.textContent}原图`);
    description.textContent = view.detail;
  });
}
