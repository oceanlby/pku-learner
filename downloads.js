const host = 'https://github.com/oceanlby/pku-learner';
const panel = document.getElementById('release');

const ICONS = {
  win: '<svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor"><path d="M3 5.55 10.35 4.5v7.15H3V5.55Zm8.4-1.2L21 3v8.65h-9.6V4.35ZM3 12.65h7.35v7.15L3 18.75v-6.1Zm8.4 0H21V21l-9.6-1.35v-7Z"/></svg>',
  mac: '<svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor"><path d="M16.36 12.68c-.02-2.1 1.72-3.12 1.8-3.17-1-1.44-2.53-1.63-3.07-1.66-1.29-.13-2.54.77-3.2.77-.67 0-1.68-.75-2.77-.73-1.41.02-2.73.83-3.45 2.1-1.49 2.58-.38 6.38 1.05 8.46.7 1.02 1.54 2.16 2.64 2.12 1.07-.04 1.47-.68 2.76-.68 1.28 0 1.65.68 2.76.66 1.15-.02 1.88-1.03 2.57-2.05.82-1.18 1.15-2.34 1.17-2.4-.03-.01-2.24-.86-2.26-3.42ZM14.27 6.38c.58-.71.97-1.68.86-2.66-.84.04-1.87.56-2.47 1.26-.53.61-1 1.61-.88 2.56.94.07 1.9-.47 2.49-1.16Z"/></svg>',
  linux: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="4 17 10 11 4 5"/><line x1="12" x2="20" y1="19" y2="19"/></svg>',
  android: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="14" height="20" x="5" y="2" rx="2"/><path d="M12 18h.01"/></svg>',
  ios: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="14" height="20" x="5" y="2" rx="2"/><path d="M10 5h4"/><path d="M12 18h.01"/></svg>',
  harmony: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M8 12h8"/><path d="M12 8v8"/></svg>',
};

function assetMeta(name) {
  if (/\.exe$/i.test(name)) return { group: 'desktop', order: 1, label: 'Windows', sub: '64 位安装程序 (.exe)', icon: ICONS.win };
  if (/\.dmg$/i.test(name) && /arm64/i.test(name)) return { group: 'desktop', order: 2, label: 'macOS · Apple 芯片', sub: 'M1 / M2 / M3 / M4 (.dmg)', icon: ICONS.mac };
  if (/\.dmg$/i.test(name)) return { group: 'desktop', order: 3, label: 'macOS · Intel', sub: 'Intel 处理器 (.dmg)', icon: ICONS.mac };
  if (/\.AppImage$/i.test(name)) return { group: 'desktop', order: 4, label: 'Linux', sub: 'x86_64 (.AppImage)', icon: ICONS.linux };
  if (/\.apk$/i.test(name)) return { group: 'mobile', order: 5, label: 'Android', sub: '直接安装 (.apk)', icon: ICONS.android };
  if (/\.ipa$/i.test(name)) return { group: 'mobile', order: 6, label: 'iOS', sub: '真机未签名包 (.ipa)', icon: ICONS.ios };
  return null;
}

function verifiedAsset(asset) {
  return typeof asset?.name === 'string' && typeof asset.browser_download_url === 'string'
    && asset.browser_download_url.startsWith(`${host}/releases/download/`);
}

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text) node.textContent = text;
  return node;
}

async function preferredInstaller(installers) {
  const agent = navigator.userAgent;
  if (/Android/i.test(agent)) return installers.find(({ name }) => /\.apk$/i.test(name));
  if (/iPhone|iPad|iPod/i.test(agent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)) {
    return installers.find(({ name }) => /\.ipa$/i.test(name));
  }
  const hints = await navigator.userAgentData?.getHighEntropyValues?.(['architecture', 'bitness']).catch(() => null);
  const platform = hints?.platform || navigator.userAgentData?.platform || navigator.platform || agent;
  const arch = hints?.architecture ?? '';
  if (/win/i.test(platform) && !/arm/i.test(arch) && hints?.bitness !== '32') {
    return installers.find(({ name }) => /\.exe$/i.test(name));
  }
  if (/mac/i.test(platform) && ['x86', 'arm'].includes(arch)) {
    return installers.find(({ name }) => /\.dmg$/i.test(name) && /arm64/i.test(name) === (arch === 'arm'));
  }
  if (/linux/i.test(platform) && (arch === 'x86' && hints?.bitness === '64' || /x86_64|x64/i.test(`${platform} ${agent}`))) {
    return installers.find(({ name }) => /\.AppImage$/i.test(name));
  }
}

function buildCard(item, isRecommended) {
  const card = el('a', `dl-card${isRecommended ? ' recommended' : ''}`);
  card.href = item.installHelp || item.browser_download_url;
  const icon = el('span', 'dl-icon');
  icon.innerHTML = item.meta.icon;
  const meta = el('span', 'dl-meta');
  const sizeText = Number.isFinite(item.size) && item.size > 0 ? ` · ${Math.max(1, Math.round(item.size / 1e6))} MB` : '';
  const description = item.helpLabel || `${item.meta.sub}${sizeText}`;
  meta.append(el('span', 'dl-name', item.meta.label), el('span', 'dl-sub', description));
  card.append(icon, meta);
  if (isRecommended) card.append(el('span', 'dl-badge', '推荐'));
  return card;
}

function buildHarmonyCard() {
  const card = el('div', 'dl-card static-card');
  const icon = el('span', 'dl-icon');
  icon.innerHTML = ICONS.harmony;
  const meta = el('span', 'dl-meta');
  meta.append(el('span', 'dl-name', '鸿蒙 HarmonyOS'), el('span', 'dl-sub', '华为浏览器打开电脑地址 → 添加到桌面'));
  card.append(icon, meta);
  return card;
}

async function renderRelease(info) {
  const assets = Array.isArray(info?.assets) ? info.assets.filter(verifiedAsset) : [];
  const versionTag = String(info?.tag_name || '').trim();
  const is111 = versionTag === 'v1.1.1';
  const installers = assets
    .filter((a) => !(is111 && /\.dmg$/i.test(a.name)) && !/-1\.1\.1-(?:manual-r1-)?mac-(?:arm64|x64)\.dmg$/i.test(a.name))
    .map((a) => ({ ...a, meta: assetMeta(a.name) }))
    .filter((a) => a.meta);

  const manualLinks = document.getElementById('mac-manual-downloads');
  if (is111) {
    const file = (name) => assets.find((a) => a.name === name && a.browser_download_url === `${host}/releases/download/v1.1.1/${name}`);
    const sums = file('SHA256SUMS.txt');
    const choices = [];
    for (const arch of ['arm64', 'x64']) {
      const name = `pku-learner-1.1.1-mac-${arch}.dmg`;
      const meta = assetMeta(name);
      const manual = sums && file(name);
      if (manual) {
        const choice = el('a', '', `选择手动安装 · ${arch === 'arm64' ? 'Apple 芯片' : 'Intel'} (.dmg)`);
        choice.href = manual.browser_download_url;
        choices.push(choice);
      }
      installers.push({
        name, meta, installHelp: manual ? '#mac-install' : `${host}/releases/tag/v1.1.1`,
        helpLabel: manual ? '未经 Apple 公证 · 查看手动安装步骤' : '前往发布页核对安装包与校验清单',
      });
    }
    if (choices.length) {
      const sumLink = el('a', '', '完整 SHA-256 校验清单');
      sumLink.href = sums.browser_download_url;
      manualLinks?.replaceChildren(...choices, sumLink);
    } else {
      const releaseLink = el('a', '', '在 v1.1.1 发布页查看安装包和校验清单');
      releaseLink.href = `${host}/releases/tag/v1.1.1`;
      manualLinks?.replaceChildren(releaseLink);
    }
  }
  installers.sort((a, b) => a.meta.order - b.meta.order);

  const versionPill = document.getElementById('hero-version');
  if (versionPill && versionTag) versionPill.textContent = versionTag;

  if (!installers.length) {
    const link = el('a', '', '前往 GitHub Releases');
    link.href = `${host}/releases`;
    panel.replaceChildren(el('p', '', '暂未读取到公开发布的安装包。'), link);
    return;
  }

  const preferred = await preferredInstaller(installers.filter((item) => !item.installHelp));
  if (preferred) {
    const hero = document.getElementById('hero-download');
    if (hero) {
      hero.href = preferred.browser_download_url;
      hero.textContent = `下载 ${preferred.meta.label} 版`;
    }
  }

  const head = el('div', 'release-head');
  const titleWrap = el('div', 'release-head-title');
  titleWrap.append(el('strong', '', '当前发布版本'), el('span', 'version-chip', versionTag || 'latest'));
  const links = el('div', 'release-links');
  const checksums = assets.find(({ name }) => name === 'SHA256SUMS.txt');
  if (checksums) {
    const sumLink = el('a', '', 'SHA256SUMS.txt');
    sumLink.href = checksums.browser_download_url;
    links.append(sumLink);
  }
  const relLink = el('a', '', '查看更新日志 →');
  relLink.href = info.html_url || `${host}/releases`;
  links.append(relLink);
  head.append(titleWrap, links);

  const desktopGroup = el('div', 'platform-group');
  desktopGroup.append(el('div', 'group-label', '桌面端'));
  const desktopGrid = el('div', 'platform-grid');
  for (const item of installers.filter((i) => i.meta.group === 'desktop')) {
    desktopGrid.append(buildCard(item, preferred?.name === item.name));
  }
  desktopGroup.append(desktopGrid);

  const mobileGroup = el('div', 'platform-group');
  mobileGroup.append(el('div', 'group-label', '移动端与鸿蒙（配对电脑同步服务使用）'));
  const mobileGrid = el('div', 'platform-grid mobile-grid');
  for (const item of installers.filter((i) => i.meta.group === 'mobile')) {
    mobileGrid.append(buildCard(item, preferred?.name === item.name));
  }
  mobileGrid.append(buildHarmonyCard());
  mobileGroup.append(mobileGrid);

  const notes = el('details', 'install-notes');
  notes.append(
    el('summary', '', '各平台安装说明'),
    el('p', '', 'macOS 芯片可在左上角「关于本机」确认；Linux 需解锁系统密钥环保存登录状态。iOS 安装包为未签名真机包，可使用 AltStore、SideStore 或 Sideloadly 安装，也可直接在 Safari 添加到主屏幕。鸿蒙设备推荐用华为浏览器访问电脑局域网地址并添加到桌面，或使用源码仓中的 apps/harmony/ 在 DevEco Studio 自建安装包。'),
  );

  panel.replaceChildren(head, desktopGroup, mobileGroup, notes);
}

try {
  const response = await fetch('./latest.json', { cache: 'no-store' });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  await renderRelease(await response.json());
} catch {
  const link = el('a', '', '前往 GitHub Releases');
  link.href = `${host}/releases`;
  panel.replaceChildren(el('p', '', '暂时无法读取发布信息。'), link);
}
