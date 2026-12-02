/* 화면 진입 애니메이션 (Anime.js v4). 장식이 아니라 "확률이 채워지고 움직인다"를 보여 주는 용도로만 쓴다.
 * 모션 줄이기 설정이 켜져 있으면 아무것도 하지 않는다. */
(function () {
  if (typeof anime === "undefined") return;
  if (window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  const { animate, stagger, svg } = anime;

  // 1) 확률 막대: 0 에서 목표 너비까지 차오른다
  const fills = document.querySelectorAll(".bar i");
  fills.forEach(el => { el.dataset.w = el.style.width; el.style.width = "0%"; });
  if (fills.length) animate(fills, {
    width: el => el.dataset.w, duration: 900, ease: "outCubic", delay: stagger(45)
  });

  // 2) 큰 확률 숫자: 0 에서 올라간다 (숫자 텍스트 노드만 바꾼다)
  document.querySelectorAll(".pick-pct").forEach((el, i) => {
    const node = el.firstChild;
    if (!node || node.nodeType !== 3) return;
    const to = parseInt(node.nodeValue, 10);
    if (isNaN(to)) return;
    const o = { v: 0 };
    node.nodeValue = "0";
    animate(o, {
      v: to,
      duration: 1000,
      delay: 150 + i * 120,
      ease: "outExpo",
      onUpdate: () => { node.nodeValue = Math.round(o.v); }
    });
  });

  // 3) 가격 추이 그래프: 선이 왼쪽에서 오른쪽으로 그려진다
  const lines = document.querySelectorAll(".chart polyline, .spark polyline");
  if (lines.length) animate(svg.createDrawable(lines), {
    draw: ["0 0", "0 1"], duration: 1100, ease: "inOutQuad", delay: stagger(60)
  });

  // 4) 채점 도장: 위에서 찍히듯 내려앉는다
  const stamp = document.querySelector(".stamp");
  if (stamp) animate(stamp, {
    scale: [2.2, 1], opacity: [0, 0.88], duration: 420, delay: 500, ease: "outBack(1.4)"
  });

  // 5) 정답 체크와 1순위 동그라미 항목
  const won = document.querySelector(".opt.won .opt-name");
  if (won) animate(won, { translateX: [-8, 0], opacity: [0, 1], duration: 500, delay: 700, ease: "outCubic" });
})();
