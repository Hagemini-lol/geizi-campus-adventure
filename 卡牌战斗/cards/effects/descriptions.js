// 详情、窥心和维护手册共用同一份效果说明。所有数值均从已注册的牌读取。
function describeEffects(card) {
  const type = card.damageType === 'magic' ? '魔法' : '物理'
  const effects = card.effects
  const rules = {
    attack: n => '以攻击力的 ' + n + '% 造成' + type + '伤害，受目标' +
      (type === '魔法' ? '魔抗' : '防御力') + '影响。',
    combo: n => '前一个主动行动为攻击时，伤害倍率增加 ' + n + ' 个百分点，合计 ' + (effects.attack + n) + '%。',
    extraCost: n => '连携多消耗 ' + n + ' AP，继承前一击的先攻、穿甲、翻面、增益与减益。仅攻击一次，闪避、格挡和暴击重新判定。',
    flipOnBlock: n => '遇格挡时翻面，基础倍率改为 ' + n + '% 并绕过本次格挡。',
    initiative: n => '先攻使本次行动的优先值在角色等级基础上增加 ' + n + '。',
    pierce: n => '本次穿甲增加 ' + n + ' 个百分点，同时削弱对应抗性和格挡减伤。总穿甲上限 100%。',
    nextAP: n => '下回合增加 ' + n + ' AP。',
    heal: n => '恢复 ' + n + ' HP，不超过生命上限。',
    power: n => '下次主动攻击的攻击力增加 ' + n + '，可叠加并跨回合保留。',
    weaken: n => '命中后对方下次攻击的攻击力降低 ' + n + '，最低为零。',
    inspect: n => '随机探明 ' + n + ' 项未知装备或技能效果，本场内可反复查看。',
    reflect: n => '受击前按自身攻击力的 ' + n + '% 造成物理反伤。攻击者死亡则中止攻击。',
    counter: n => '受到实际伤害且存活时，以自身攻击力的 ' + n + '% 造成物理反击。',
    block: n => (n === 100 ? '完全格挡。' : '') + '下一次未闪避的攻击减伤 ' + n +
      '%，不改变防御力或魔抗。实际减伤率为格挡率 ×（1 − 攻击方穿甲率）。',
    dodge: n => '下一次攻击有 ' + n + '% 概率完全避开。多张闪避牌同时消耗，合并概率为 1 减去各牌失败率的乘积，上限 ' +
      dodgeLimit + '%。成功时保留格挡，失败后照常判定格挡。',
    dodgePower: n => '闪避成功后，下次攻击力增加 ' + n + '，可跨回合保留。',
    dodgeAP: n => '闪避成功后，下回合增加 ' + n + ' AP。',
  }
  const rows = Object.entries(effects).map(([key,n]) => rules[key]?.(n) ?? key + ' · ' + n)
  if (card.group) rows.push('每回合最多安排 1 张' + card.group + '牌。')
  if (card.response) rows.push('自动响应。未触发的普通牌回到牌堆，派生牌在回合结束时消失。')
  return rows
}
