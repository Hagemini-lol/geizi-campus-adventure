const titlePage=document.getElementById('title')
const enterBattle=document.getElementById('enter')
async function playDemo(){
  if(Moonkeep.current)return
  titlePage.hidden=true
  document.getElementById('error').textContent=''
  try{
    window.lastBattle=await Moonkeep.battle(demoEncounter)
  }catch(e){
    document.getElementById('error').textContent=e.message
  }finally{
    titlePage.hidden=false
    enterBattle.focus()
  }
}
enterBattle.onclick=playDemo
playDemo()
