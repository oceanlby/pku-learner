const host = 'https://github.com/oceanlby/pku-learner';
const panel = document.getElementById('release');

function node(tag, text, className) {
  const element = document.createElement(tag);
  if (text) element.textContent = text;
  if (className) element.className = className;
  return element;
}

function assetLabel(name) {
  if (/\.exe$/i.test(name)) return 'Windows x64';
  if (/\.dmg$/i.test(name)) return `macOS · ${/arm64/i.test(name) ? 'Apple 芯片' : 'Intel'}`;
  if (/\.AppImage$/i.test(name)) return 'Linux · AppImage';
  if (/\.deb$/i.test(name)) return 'Linux · DEB';
  if (/\.apk$/i.test(name)) return 'Android · APK';
  if (/\.ipa$/i.test(name)) return 'iOS · IPA（未签名）';
  return '';
}

function isMobileAsset(name) {
  return /\.(?:apk|ipa)$/i.test(name);
}

function verifiedAsset(asset) {
  return typeof asset?.name === 'string' && typeof asset.browser_download_url === 'string'
    && asset.browser_download_url.startsWith(`${host}/releases/download/`);
}

async function preferredInstaller(installers) {
  const agent = navigator.userAgent;
  if (/Android/i.test(agent)) {
    return installers.find(({ name }) => /\.apk$/i.test(name));
  }
  if (/iPhone|iPad|iPod/i.test(agent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)) {
    return installers.find(({ name }) => /\.ipa$/i.test(name));
  }
  const hints = await navigator.userAgentData?.getHighEntropyValues?.(['architecture', 'bitness']).catch(() => null);
  const platform = hints?.platform || navigator.userAgentData?.platform || navigator.platform || agent;
  const architecture = hints?.architecture ?? '';
  if (/win/i.test(platform) && !/arm/i.test(architecture) && hints?.bitness !== '32') {
    return installers.find(({ name }) => /\.exe$/i.test(name));
  }
  if (/mac/i.test(platform) && ['x86', 'arm'].includes(architecture)) {
    return installers.find(({ name }) => /\.dmg$/i.test(name) && /arm64/i.test(name) === (architecture === 'arm'));
  }
  if (/linux/i.test(platform) && (architecture === 'x86' && hints?.bitness === '64' || /x86_64|x64/i.test(platform + ' ' + agent))) {
    return installers.find(({ name }) => /\.AppImage$/i.test(name));
  }
}

async function renderRelease(info) {
  const assets = Array.isArray(info?.assets) ? info.assets.filter(verifiedAsset) : [];
  const installers = assets.filter(({ name }) => assetLabel(name));
  const link = node('a', '查看发布记录');
  link.href = `${host}/releases`;
  if (!installers.length) {
    panel.replaceChildren(node('p', '目前暂无公开发布的安装包。'), link);
    return;
  }
  const preferred = await preferredInstaller(installers);
  if (preferred) {
    const hero = document.getElementById('hero-download');
    hero.href = preferred.browser_download_url;
    hero.textContent = `下载 ${assetLabel(preferred.name)} 版`;
  }
  const title = node('div', '', 'release-top');
  title.append(node('strong', `最新版本 ${String(info.tag_name).replace(/^v/, '')}`), link);
  const desktopItems = installers.filter(({ name }) => !isMobileAsset(name));
  const mobileItems = installers.filter(({ name }) => isMobileAsset(name));
  const buildList = (items) => {
    const list = node('div', '', 'release-list');
    for (const { name, browser_download_url, size } of items) {
      const label = assetLabel(name);
      const file = node('a', label, `button${preferred?.name === name ? ' primary' : ''}`);
      file.href = browser_download_url;
      if (Number.isFinite(size) && size > 0) file.append(node('small', `${Math.max(1, Math.round(size / 1e6))} MB`));
      list.append(file);
    }
    return list;
  };
  const children = [title, buildList(desktopItems)];
  if (mobileItems.length) {
    const mobileTitle = node('p', '移动端（Android / iOS / 鸿蒙免安装 PWA）');
    mobileTitle.style.margin = '14px 0 6px';
    mobileTitle.style.fontWeight = '600';
    children.push(mobileTitle, buildList(mobileItems));
  }
  panel.replaceChildren(...children);
  const checksums = assets.find(({ name }) => name === 'SHA256SUMS.txt');
  if (checksums) {
    const checksumLink = node('a', 'SHA-256 校验文件');
    checksumLink.href = checksums.browser_download_url;
    panel.append(checksumLink);
  }
}

try {
  const response = await fetch('./latest.json', { cache: 'no-store' });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  await renderRelease(await response.json());
} catch {
  const link = node('a', '前往 GitHub Releases');
  link.href = `${host}/releases`;
  panel.replaceChildren(node('p', '暂时无法读取发布信息。'), link);
}
