"""Called inside the Blender campus builder. Actors share body meshes and joint origins."""
def build_cast(group,part):
    students="zhao_mugei lao_li lao_chou lao_ao lao_dong lao_shuo la_jiao gou_ga yang_zi wr student_male student_female legacy_student_1 legacy_student_2 legacy_student_3 legacy_student_4".split()
    faculty="homeroom_teacher english_teacher wen_cong fei_yan cook_hu clerk_qiu worker_hou warden_chen warden_zhou print_luo sports_du history_tian chemistry_he math_feng chinese_xu".split()
    hair=['241f2b','583a2e','34232b','25202a','452d23','231c22','843c29','342437','312a3a','6d4b39']
    jackets=['445465','9e5549','4a645e','293449','e4ddc5','8d4748','52657b','905f44','444955','555671']
    profiles={}
    for i,name in enumerate(students+faculty):
        adult=name in faculty
        style=i%5
        color=hair[i%len(hair)]
        if name=='fei_yan':color='946c46'
        if name in ['gou_ga','la_jiao','wr','student_female','english_teacher','warden_chen']:style=4
        coat=jackets[(i-len(students))%len(jackets)] if adult else '168d86'
        group('look_'+name)
        if style==1:
            part(color,-.061,.144,1.809,.31,.12,.14,'ball',-.31)
        if style==2:
            part(color,.035,0,1.86,.39,.3,.16,'rock',.16)
        if style==3:
            for s in [-1,0,1]:part(color,s*.092,0,1.88,.19,.26,.21,'cone',s*.4)
        if style==4:
            part(color,0,-.147,1.56,.45,.245,.52,'ball')
            for s in [-1,1]:part(color,.178*s,.025,1.593,.114,.24,.39,'ball',s*.14)
        if name=='fei_yan':
            part('142332',0,.164,1.126,.434,.071,.436)
            for s in [-1,1]:part('455265',s*.144,.208,1.039,.115,.05,.142)
            part('dabf78',.124,.211,1.245,.072,.018,.088,'rock')
        elif adult:
            part('f0e5d4',0,.166,1.31,.175,.025,.17,'box',.785)
            part('713945',0,.19,1.19,.052,.023,.227)
        if name in ['cook_hu','worker_hou']:
            part('f6ebd5' if name=='cook_hu' else 'e7ad40',0,0,1.87,.51,.46,.21,'ball')
        if name=='wr':
            part('792953',0,.02,1.404,.52,.4,.09,'ball')
        profiles[name]={'hair':color,'coat':coat,'glasses':name in ['zhao_mugei','lao_li','lao_shuo','homeroom_teacher','math_feng','wen_cong','legacy_student_2'],'student':not adult,'height':1 if i==0 else round(.926+(i*7%13)*.01,3)}
    for name in ['book_eater','book_eater_queen','empty_uniform','empty_uniform_leader','dry_branch','dry_branch_ancient','gate_entity']:
        group(name)
        gold='ffca64'
        dark='22182e'
        if name.startswith('book'):
            for s in [-1,1]:
                part('833944',s*.36,0,.87,.77,.21,1.02,'box',s*.23,s*.45)
                part('d6b579',s*.36,.098,.87,.675,.18,.89,'box',s*.21,s*.45)
                for j in range(5):part('5c332f',s*.37,.217,.65+j*.1,.42,.025,.022,'box',s*.18,s*.45)
                for j in range(3):part('e1bf89',s*(.74+j*.14),0,1.29-j*.16,.24,.11,.75,'rock',s*.76)
            part(dark,0,.26,.96,.56,.24,.51,'ball')
            part('ff6f46',0,.39,.97,.29,.04,.14,'ball')
            part(dark,0,.42,.97,.055,.03,.13)
            if 'queen' in name:
                for j in range(-2,3):part(gold,j*.134,0,1.58,.21,.24,.41,'cone',j*.2)
        elif name.startswith('empty'):
            part('156167',0,0,1.04,.67,.42,.86)
            part(dark,0,.02,1.65,.56,.49,.65,'ball')
            part('10434f',0,0,1.44,.84,.56,.25,'ball')
            part('ccdacc',0,.22,1.05,.027,.02,.81)
            for s in [-1,1]:
                part('156167',s*.52,0,1.12,.225,.33,.86,'box',-s*.43)
                part('d7d6be',s*.539,.17,1.13,.038,.015,.76,'box',-s*.43)
                part('ff6550',s*.11,.26,1.68,.114,.039,.046,'box',s*.23)
                if 'leader' in name:part(gold,s*.23,0,1.91,.14,.17,.58,'cone',s*.39)
        elif name.startswith('dry'):
            part('593729',0,0,.92,.66,.55,1.63,'rock')
            for s in [-1,1]:
                part('77492d',s*.52,0,1.23,.17,.22,1.16,'box',s*.72)
                for i in range(3):
                    part('925232',s*(.52+.16*i),0,1.73,.09,.12,.67,'cone',s*(i-1)*.41)
                    part('64382a',s*.35,.28*(i-1),.27,.19,.21,1.0,'rock',-s*.94)
                part(gold,s*.13,.239,1.16,.124,.056,.085,'ball')
            if 'ancient' in name:part('734066',0,0,2.01,1.35,.81,.73,'rock')
        else:
            for s in [-1,1]:
                part('343454',s*.64,0,1.03,.27,.36,2.06)
                part(gold,s*.64,.19,1.03,.038,.027,2.09)
            part('564870',0,0,2.11,1.77,.42,.25)
            part('261536',0,0,1.04,1.11,.15,2.02)
            for i in range(7):part('b685e3',0,.14,1.05,.089,.12,1.53,'box',i*.449)
            part(gold,0,.21,1.05,.61,.22,.32,'ball')
            part(dark,0,.33,1.05,.086,.05,.31)
    return profiles
