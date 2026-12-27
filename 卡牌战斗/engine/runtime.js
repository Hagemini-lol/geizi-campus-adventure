// Only the running module owns a document. Message ports also work under file://.
window.Moonkeep=(()=>{
  const registry=new Map()
  let active=null
  function register(id,entry){
    if(registry.has(id))throw Error('模块已注册 '+id)
    registry.set(id,new URL(entry,document.baseURI).href)
  }
  function run(id,context={}){
    if(active)return Promise.reject(Error('已有运行中的模块'))
    if(!registry.has(id))return Promise.reject(Error('未知模块 '+id))
    return new Promise((resolve,reject)=>{
      const frame=document.createElement('iframe')
      const channel=new MessageChannel()
      const port=channel.port1
      frame.title=id
      const timeout=setTimeout(()=>finish(null,Error('模块启动超时')),12000)
      function finish(result,error){
        if(active?.frame!==frame)return
        clearTimeout(timeout)
        channel.port2.close();port.close()
        frame.remove()
        active=null
        if(error)reject(error)
        else resolve(result)
      }
      active={id,frame,finish}
      port.onmessage=({data})=>{
        if(data?.type==='pose')window.dispatchEvent(new CustomEvent('campus-action',{detail:data.pose}))
        if(data?.type==='ready'){clearTimeout(timeout);frame.focus()}
        if(data?.type==='complete')finish(data.result)
        if(data?.type==='error')finish(null,Error(data.message))
      }
      frame.addEventListener('load',()=>{
        try{frame.contentWindow.postMessage({type:'moonkeep:start',id,context},'*',[channel.port2])}
        catch(error){finish(null,error)}
      },{once:true})
      frame.src=registry.get(id)
      document.body.append(frame)
    })
  }
  register('battle',new URL('../modules/battle/index.html',document.currentScript.src).href)
  return {register,run,battle:context=>run('battle',context),
    cancel:()=>active?.finish({outcome:'cancelled'}),get current(){return active?.id??null}}
})()

