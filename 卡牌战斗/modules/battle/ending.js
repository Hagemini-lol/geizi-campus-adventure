const ending=(()=>{
  const game=$('game'),screen=document.createElement('section')
  screen.id='ending'
  screen.hidden=true
  game.append(screen)
  const tips=[
    '未使用的行动点会在回合结束后清零。',
    '响应牌会在条件满足时自动触发，无需安排先后顺序。',
    '带有「派生」标记的牌只保留一回合，出牌前别忘了看一眼。',
    '部分连携会额外消耗行动点，选牌时可以查看行动顺序。',
    '随机抽到的牌可以保留到后续回合。'
  ]
  let tipIndex=-1
  function lock(value){
    for(const node of game.children)if(node!==screen)node.inert=value
  }
  function reset(){
    screen.replaceChildren();screen.hidden=true
    game.classList.remove('lost','won','home')
    lock(false)
  }
  function home(){
    game.className='home'
    screen.hidden=false
    screen.innerHTML='<div class="crest"></div><button id="enter">进入战斗</button>'
    $('enter').onclick=init
  }
  function finish(result,reason){
    if(over)return
    over=true;busy=auto=paused=false
    ++epoch
    handInput.cancel();selected=[]
    clearTimeout(timer);clearTimeout(toastTimer)
    actionHint.update()
    $('notice').replaceChildren();$('overlay').hidden=true
    const leaveBattle=()=>{if(!battleModule.finish(result,reason))home()}
    log.push(result+' · '+reason)
    lock(true)
    if(result==='胜利'||result==='平局'||result==='已认输'){leaveBattle();return}
    game.className='lost'
    screen.hidden=false
    screen.innerHTML='<h1>失败</h1>'
    tipIndex=(tipIndex+1)%tips.length
      screen.insertAdjacentHTML('beforeend','<div class="loss-info"><small>—　TIPS　—</small><p>'+tips[tipIndex]+'</p><nav><button id="retry">重新开始</button><button id="leave">退出</button></nav></div>')
      $('retry').onclick=init
      $('leave').onclick=leaveBattle

  }
  return {reset,finish}
})()

