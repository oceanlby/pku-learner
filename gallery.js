const views = {
  review: { alt: 'PKU Learner 复习中心', detail: '核对考场和座位，接着上次的页码读。点「考前 10 分钟」，用错页、闪卡和重点公式做一轮速练。' },
  calendar: { alt: 'PKU Learner 晚间日程', detail: '从早八到晚课，点击空白处添加日程。跨夜活动在两天里分段显示，点任一段都能编辑。' },
  agenda: {
    alt: '近期日程和课程资料库',
    detail: '筛出未交作业或考试，查看时间和考场，再把筛选结果导出为日历文件。',
  },
  hero: {
    alt: 'PKU Learner 桌面端与手机端界面预览',
    detail: '电脑端同步教学网资料库，手机端（Android / iOS / 鸿蒙）局域网配对后随时查看并支持离线缓存。',
  },
  library: {
    alt: 'PKU Learner 课程资料库、目录分组与 14 天截止提醒',
    detail: '按学期管理课程与原目录结构，14 天内考试与作业支持一键加入日历或导出 .ics。',
  },
  search: {
    alt: '跨课程全文搜索结果，命中笔记、转写与已提取课件',
    detail: '一个关键词同时搜索本学期笔记、语音转写与已提取 PDF 课件正文，点击直达对应位置。',
  },
  split: {
    alt: '双栏对照阅读器：左侧 Markdown 公式笔记，右侧课堂语音转写',
    detail: '讲义、笔记与带时间段的课堂转写可左右对照阅读，支持应用内直接编辑和导出 PDF。',
  },
  flashcards: {
    alt: '课程笔记自动生成的本地闪卡自测界面',
    detail: '无需 AI 费用，直接按课程笔记章节生成交互式闪卡，支持 LaTeX 公式与掌握度记录。',
  },
  overview: {
    alt: '本学期成绩与学习进度总览页',
    detail: '一页查看本学期所有课程的已出分成绩、作业提交状态、课件下载与笔记覆盖率。',
  },
};

const links = document.querySelectorAll('.showcase-tabs a');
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
      const on = item === link;
      item.classList.toggle('active', on);
      if (on) item.setAttribute('aria-current', 'true');
      else item.removeAttribute('aria-current');
    }
    image.classList.add('is-swapping');
    const nextSrc = link.getAttribute('href');
    const pre = new Image();
    pre.onload = () => {
      if (!link.classList.contains("active")) return;
      image.src = nextSrc;
      image.alt = view.alt;
      image.classList.remove('is-swapping');
    };
    pre.onerror = () => {
      if (!link.classList.contains("active")) return;
      image.src = nextSrc;
      image.classList.remove('is-swapping');
    };
    pre.src = nextSrc;
    original.href = full.href = nextSrc;
    full.setAttribute('aria-label', `查看${link.textContent}原图`);
    description.textContent = view.detail;
  });
}
