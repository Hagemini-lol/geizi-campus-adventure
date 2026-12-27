// Hosted by the offline WebView. The game owns stats, progression and rewards.
const bridge = window.chrome.webview
const post = data => bridge.postMessage(JSON.stringify(data))
bridge.addEventListener('message', async event => {
  if (event.data === 'captured') return
  const config = event.data
  try {
    const id=config.enemy.model||config.enemy.id
    const personal=config.localRig?await localActor(id):null
    const world=createCampus(document.querySelector('canvas'),id,personal)
    const {x,z}=config.location
    if(config.location.room)await world.enterRoom(config.location)
    else if(x>6&&x<314&&z>10&&z<349&&!world.blocked(x,z,4)) world.rival.p.set(x,.015,z)
    world.fight(true)
    function frame(t){world.draw(t);requestAnimationFrame(frame)}
    requestAnimationFrame(frame)
    const battle = Moonkeep.battle(config)
    if (config.verify) {
      const timer = setInterval(() => {
        const frame = document.querySelector('iframe')?.contentWindow
        if (!frame?.document.querySelector('#hand .card')) return
        clearInterval(timer)
        setTimeout(() => {
          bridge.postMessage('capture')
          setTimeout(() => {
            if (config.verify === 'escape') {
              frame.document.querySelector('#top button').click()
              frame.document.querySelector('#modal button').click()
            } else {
              frame.document.getElementById('auto').click()
            }
          }, 700)
        }, 750)
      }, 100)
    }
    post(await battle)
  } catch(error) { post({outcome:'error',message:String(error.message)}) }
})
bridge.postMessage('ready')
