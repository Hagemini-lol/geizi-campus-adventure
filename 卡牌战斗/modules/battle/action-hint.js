// The first prompt stays until the seal is used. Later prompts require manual idle time.
const actionHint=(()=>{
  const hint=$('go-hint'),idleMs=15000
  let timeout,first=true
  function active(){
    return !auto&&!busy&&!over&&!paused&&!document.hidden
  }
  function update(){
    clearTimeout(timeout)
    hint.hidden=!first||!active()
    if(!first&&active())timeout=setTimeout(()=>{
      if(active())hint.hidden=false
    },idleMs)
  }
  for(const event of ['pointerdown','pointermove','keydown','wheel','visibilitychange']){
    document.addEventListener(event,update,{passive:true,capture:true})
  }
  return {
    update,
    reset(){first=true;update()},
    used(){first=false;update()}
  }
})()
