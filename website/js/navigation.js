// Re-align deep links after web fonts and mathematical typesetting have settled.
(() => {
  let moved=false;
  for (const event of ['wheel','touchstart','keydown','pointerdown']) {
    addEventListener(event,()=>{ moved=true; },{passive:true});
  }
  async function align() {
    const fragment=location.hash.slice(1);
    if (!fragment || fragment.startsWith('i=')) return;
    const target=document.getElementById(fragment);
    if(!target) return;
    const position=()=>{
      if(moved || location.hash.slice(1)!==fragment) return;
      const top=target.getBoundingClientRect().top;
      if(top<60 || top>160) target.scrollIntoView({block:'start',behavior:'instant'});
    };
    await Promise.allSettled([document.fonts?.ready,window.MathJax?.startup?.promise]);
    requestAnimationFrame(()=>requestAnimationFrame(position));
    setTimeout(position,450);
  }
  addEventListener('load',align);
  addEventListener('hashchange',()=>{moved=false;align();});
})();
