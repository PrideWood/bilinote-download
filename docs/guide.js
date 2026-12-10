(() => {
  const guide = document.querySelector('[data-tour]');
  if (!guide) return;

  // Coordinates are CSS pixels in the 1120 × 675 captures of the packaged Mac app.
  const frames = [
    { shot: 'home', focus: [985, 9, 54, 53], zoom: 1,
      title: '打开右上角的设置', description: '解压并双击 BiliNote.app 后，浏览器会打开本机网页。点右上角的齿轮，展开设置。', action: '模拟点击设置' },
    { shot: 'settings', focus: [650, 205, 375, 45], zoom: 1.16,
      title: '选择 Whisper 转写模型', description: '在「语音转文字模型」中选择一个模型。初次试用可选 Tiny，下载约 75 MB。', action: '模拟选择 Tiny 模型' },
    { shot: 'model', focus: [333, 256, 454, 207], zoom: 1.11,
      title: '确认安装，等模型下完', description: '点「安装」，模型会下载到 Mac。下载期间保持 BiliNote 运行。已有字幕的视频可以直接读取字幕。', action: '模拟确认安装' },
    { shot: 'settings', focus: [649, 263, 376, 105], zoom: 1.23,
      title: '在本机填写 API Key', description: '要生成笔记，先选 OpenAI、DeepSeek 或兼容接口，再填自己的 Key。只做转写，可以留空。', action: '模拟完成 API 设置' },
    { shot: 'home', focus: [193, 411, 734, 131], zoom: 1.07,
      title: '粘贴链接或上传视频', description: '回到首页，粘贴视频链接后点「转写」，也可以直接点「上传本地视频」。', action: '模拟导入并查看示例结果' },
    { shot: 'result', focus: [487, 100, 298, 62], zoom: 1.19,
      title: '打开处理完成的记录', description: '在历史视频中打开刚完成的任务，再用右侧标签切换笔记、转录、知识点和思维导图。画面使用示例结果。', action: '从第一步重看演示' }
  ];

  const stage = guide.querySelector('.tour-stage');
  const view = guide.querySelector('.tour-view');
  const scene = guide.querySelector('.tour-scene');
  const spotlight = guide.querySelector('.tour-spot');
  const shots = [...guide.querySelectorAll('.tour-shot')];
  const navigation = guide.querySelector('.tour-steps');
  const steps = [...navigation.querySelectorAll('a')];
  const controls = guide.querySelector('.tour-panel-header');
  const play = controls.querySelector('[data-action="play"]');
  const playHint = play.nextElementSibling;
  const marker = spotlight.querySelector('.tour-marker');
  const caption = guide.querySelector('.tour-caption');
  const captionNumber = caption.querySelector('.tour-caption-number');
  const title = caption.querySelector('h3');
  const description = caption.querySelector('.tour-description');
  const lastStep = frames.length - 1;
  const playbackInterval = 5200;
  const linkedStep = steps.findIndex((link) => link.hash === location.hash);
  let current = Math.max(0, linkedStep);
  let timer = null;

  function positionCaption(bounds, width, height) {
    stage.classList.remove('has-floating-caption');
    if (width < 590) return;

    const padding = 18;
    const gap = 16;
    const noteWidth = Math.min(258, width * 0.38);
    caption.style.setProperty('--note-width', `${noteWidth}px`);
    stage.classList.add('has-floating-caption');
    const noteHeight = caption.offsetHeight;
    const { left, top, right, bottom } = bounds;
    const limit = (value, maximum) => Math.max(padding, Math.min(value, maximum - padding));
    const beside = limit((top + bottom - noteHeight) / 2, height - noteHeight);
    const centered = limit((left + right - noteWidth) / 2, width - noteWidth);
    const placements = [
      { available: left - gap - padding, size: noteWidth, x: left - gap - noteWidth, y: beside },
      { available: width - right - gap - padding, size: noteWidth, x: right + gap, y: beside },
      { available: top - gap - padding, size: noteHeight, x: centered, y: top - gap - noteHeight },
      { available: height - bottom - gap - padding, size: noteHeight, x: centered, y: bottom + gap }
    ];
    const placement = placements.find(({ available, size }) => available >= size);
    if (!placement) {
      stage.classList.remove('has-floating-caption');
      return;
    }
    caption.style.left = `${placement.x}px`;
    caption.style.top = `${placement.y + view.offsetTop}px`;
  }

  function focusFrame() {
    const { focus: [x, y, w, h], zoom } = frames[current];
    const width = view.clientWidth;
    const height = view.clientHeight;
    if (!width || !height) return;
    const fit = Math.max(width / 1120, height / 675);
    const desiredScale = width < 530 ? Math.max(fit, width / 560) : fit * zoom;
    const scale = Math.max(fit, Math.min(desiredScale, width / (w + 30), height / (h + 30)));
    const offset = (frame, image, center) => Math.min(0, Math.max(frame - image * scale, frame / 2 - center * scale));
    const left = offset(width, 1120, x + w / 2);
    const top = offset(height, 675, y + h / 2);
    scene.style.transform = `translate(${left}px, ${top}px) scale(${scale})`;
    spotlight.style.left = `${x}px`;
    spotlight.style.top = `${y}px`;
    spotlight.style.width = `${w}px`;
    spotlight.style.height = `${h}px`;
    marker.style.setProperty('--marker-scale', `${1 / scale}`);
    positionCaption({ left: left + x * scale, top: top + y * scale,
      right: left + (x + w) * scale, bottom: top + (y + h) * scale }, width, height);
  }

  function render() {
    const frame = frames[current];
    shots.forEach((shot) => shot.classList.toggle('is-current', shot.dataset.shot === frame.shot));
    steps.forEach((link, index) => {
      if (index === current) link.setAttribute('aria-current', 'step');
      else link.removeAttribute('aria-current');
    });
    const number = String(current + 1).padStart(2, '0');
    marker.textContent = number;
    captionNumber.textContent = number;
    title.textContent = frame.title;
    description.textContent = frame.description;
    spotlight.setAttribute('aria-label', frame.action);
    focusFrame();
  }

  function updatePlayback(playing) {
    const label = playing ? '暂停演示' : '播放演示';
    play.dataset.icon = playing ? 'pause' : 'play';
    play.setAttribute('aria-label', label);
    playHint.textContent = label;
    caption.setAttribute('aria-live', playing ? 'off' : 'polite');
  }

  function pause() {
    clearTimeout(timer);
    timer = null;
    updatePlayback(false);
  }

  function goTo(index) {
    pause();
    current = (index + frames.length) % frames.length;
    render();
  }

  function scheduleNext() {
    timer = setTimeout(() => {
      current += 1;
      render();
      if (current === lastStep) pause();
      else scheduleNext();
    }, playbackInterval);
  }

  steps.forEach((link, index) => link.addEventListener('click', (event) => {
    if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;
    event.preventDefault();
    goTo(index);
  }));
  controls.querySelector('[data-action="restart"]').addEventListener('click', () => goTo(0));
  spotlight.addEventListener('click', () => goTo(current + 1));
  play.addEventListener('click', () => {
    if (timer !== null) {
      pause();
      return;
    }
    updatePlayback(true);
    if (current === lastStep) {
      current = 0;
      render();
    }
    scheduleNext();
  });
  guide.addEventListener('keydown', (event) => {
    if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;
    if (event.key === 'ArrowRight' || (event.key === 'ArrowLeft' && current > 0)) {
      event.preventDefault();
      goTo(current + (event.key === 'ArrowRight' ? 1 : -1));
    }
  });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) pause();
  });

  guide.classList.add('is-ready');
  controls.hidden = false;
  navigation.hidden = false;
  spotlight.hidden = false;
  render();
  new ResizeObserver(focusFrame).observe(view);
  requestAnimationFrame(() => guide.classList.add('is-animated'));
})();
