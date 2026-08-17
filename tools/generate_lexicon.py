"""Generate the offline ArkTS lexicon used by the input method.

The generated character index covers every valid Han character in the GB2312
level-1 and level-2 zones (6,763 characters).  Runtime code has no Python or
network dependency.
"""

from __future__ import annotations

import argparse
import json
from collections import defaultdict
from pathlib import Path

from pypinyin import Style, pinyin


PHRASES: dict[str, list[str]] = {
    "a": ["啊", "阿", "吖"],
    "ai": ["爱", "哎", "唉", "矮", "挨", "碍"],
    "an": ["安", "按", "案", "暗", "岸"],
    "ba": ["吧", "把", "八", "爸", "巴", "拔"],
    "bai": ["白", "百", "摆", "败", "拜"],
    "ban": ["办", "半", "班", "版", "搬", "伴"],
    "bang": ["帮", "棒", "榜", "邦", "绑"],
    "bao": ["包", "报", "保", "宝", "抱", "暴"],
    "bei": ["被", "北", "备", "背", "杯", "倍"],
    "ben": ["本", "奔", "笨"],
    "bi": ["比", "必", "笔", "闭", "毕", "币", "避"],
    "bian": ["边", "变", "便", "编", "遍", "扁"],
    "bie": ["别", "憋", "瘪"],
    "bing": ["并", "病", "冰", "兵", "饼"],
    "bo": ["波", "播", "博", "伯", "薄", "拨"],
    "bu": ["不", "部", "步", "补", "布", "捕"],
    "cai": ["才", "菜", "猜", "财", "采", "彩"],
    "can": ["参", "餐", "残", "灿", "惨"],
    "ce": ["测", "册", "侧", "策"],
    "cha": ["查", "差", "茶", "插", "叉"],
    "chang": ["长", "常", "场", "唱", "厂", "尝"],
    "che": ["车", "撤", "彻", "扯"],
    "cheng": ["成", "程", "城", "称", "承", "乘"],
    "chi": ["吃", "持", "迟", "尺", "赤", "齿"],
    "chu": ["出", "处", "初", "除", "楚", "触"],
    "ci": ["次", "此", "词", "辞", "磁"],
    "cong": ["从", "聪", "丛", "葱"],
    "cuo": ["错", "措", "搓", "挫"],
    "da": ["大", "打", "达", "答", "搭"],
    "dai": ["带", "代", "待", "袋", "戴"],
    "dan": ["但", "单", "担", "蛋", "淡", "丹"],
    "dang": ["当", "党", "档", "挡", "荡"],
    "dao": ["到", "道", "倒", "导", "刀", "岛"],
    "de": ["的", "得", "德"],
    "deng": ["等", "灯", "登", "邓"],
    "di": ["地", "第", "低", "底", "弟", "递"],
    "dian": ["点", "电", "店", "典", "垫"],
    "ding": ["定", "顶", "订", "丁", "盯"],
    "dong": ["动", "东", "懂", "冬", "洞"],
    "dou": ["都", "斗", "豆", "抖", "逗"],
    "du": ["度", "读", "独", "毒", "堵", "肚"],
    "dui": ["对", "队", "堆"],
    "duo": ["多", "躲", "朵", "夺", "剁"],
    "e": ["饿", "额", "恶", "鹅", "俄"],
    "en": ["恩", "嗯"],
    "er": ["而", "二", "儿", "耳"],
    "fa": ["发", "法", "罚", "乏"],
    "fan": ["饭", "反", "翻", "凡", "烦", "返"],
    "fang": ["方", "放", "房", "防", "访"],
    "fei": ["非", "飞", "费", "肥", "废"],
    "fen": ["分", "份", "粉", "奋", "纷"],
    "feng": ["风", "封", "峰", "丰", "疯"],
    "fu": ["服", "付", "福", "父", "复", "府", "富"],
    "gai": ["该", "改", "盖", "概"],
    "gan": ["干", "感", "敢", "赶", "甘"],
    "gang": ["刚", "港", "钢", "岗"],
    "gao": ["高", "告", "搞", "稿", "糕"],
    "ge": ["个", "各", "哥", "歌", "格", "割"],
    "gei": ["给"],
    "gen": ["跟", "根"],
    "geng": ["更", "耕", "梗"],
    "gong": ["工", "公", "功", "共", "供", "宫"],
    "gou": ["够", "购", "狗", "沟", "构"],
    "gu": ["故", "古", "顾", "股", "骨", "鼓"],
    "guan": ["关", "管", "官", "观", "馆", "惯"],
    "guang": ["光", "广", "逛"],
    "gui": ["规", "贵", "归", "鬼", "桂"],
    "guo": ["国", "过", "果", "锅", "郭"],
    "ha": ["哈", "蛤"],
    "hai": ["还", "海", "孩", "害"],
    "han": ["汉", "含", "喊", "寒", "汗"],
    "hang": ["行", "航", "杭"],
    "hao": ["好", "号", "浩", "豪", "毫"],
    "he": ["和", "合", "喝", "河", "何", "核"],
    "hen": ["很", "狠", "恨"],
    "hong": ["红", "宏", "洪", "轰"],
    "hou": ["后", "候", "厚", "猴"],
    "hu": ["乎", "户", "湖", "护", "互", "呼"],
    "hua": ["话", "花", "华", "画", "化", "滑"],
    "huan": ["还", "换", "欢", "环", "缓"],
    "huang": ["黄", "慌", "皇", "晃"],
    "hui": ["会", "回", "灰", "汇", "惠", "挥"],
    "hun": ["混", "婚", "魂"],
    "huo": ["或", "活", "火", "货", "获", "伙"],
    "ji": ["机", "几", "及", "级", "即", "记", "家", "己"],
    "jia": ["家", "加", "价", "假", "架", "佳"],
    "jian": ["见", "件", "间", "建", "简", "检", "键"],
    "jiang": ["将", "讲", "江", "奖", "降"],
    "jiao": ["叫", "教", "交", "较", "角", "脚"],
    "jie": ["接", "解", "结", "界", "节", "姐"],
    "jin": ["进", "今", "近", "金", "仅", "尽"],
    "jing": ["经", "京", "精", "景", "竟", "静"],
    "jiu": ["就", "九", "久", "酒", "旧", "救"],
    "ju": ["具", "局", "句", "居", "举", "据"],
    "jue": ["觉", "决", "绝", "角", "掘"],
    "kai": ["开", "凯", "慨"],
    "kan": ["看", "刊", "砍", "坎"],
    "ke": ["可", "科", "克", "客", "课", "刻"],
    "kong": ["空", "控", "孔", "恐"],
    "kuai": ["快", "块", "筷"],
    "lai": ["来", "赖", "莱"],
    "lan": ["蓝", "兰", "懒", "栏"],
    "lao": ["老", "劳", "牢", "姥"],
    "le": ["了", "乐"],
    "lei": ["类", "累", "泪", "雷"],
    "li": ["里", "理", "力", "利", "离", "立", "李"],
    "lian": ["连", "脸", "联", "练", "恋"],
    "liang": ["两", "量", "亮", "良", "辆"],
    "liao": ["了", "料", "聊", "疗"],
    "lin": ["林", "临", "邻", "淋"],
    "ling": ["另", "领", "令", "零", "灵"],
    "liu": ["六", "流", "留", "刘", "柳"],
    "long": ["龙", "隆", "笼"],
    "lu": ["路", "录", "露", "陆", "炉"],
    "lun": ["论", "轮", "伦"],
    "luo": ["落", "罗", "洛", "络"],
    "ma": ["吗", "妈", "马", "码", "麻"],
    "mai": ["买", "卖", "麦", "埋"],
    "man": ["慢", "满", "蛮", "漫"],
    "mang": ["忙", "盲", "芒"],
    "mao": ["毛", "猫", "冒", "帽"],
    "me": ["么"],
    "mei": ["没", "每", "美", "妹", "梅"],
    "men": ["们", "门", "闷"],
    "mi": ["米", "密", "迷", "秘"],
    "mian": ["面", "免", "棉", "眠"],
    "ming": ["名", "明", "命", "鸣"],
    "mo": ["么", "末", "模", "摸", "莫"],
    "mu": ["目", "木", "母", "幕", "墓"],
    "na": ["那", "哪", "拿", "纳"],
    "nan": ["难", "男", "南"],
    "ne": ["呢"],
    "nei": ["内", "哪"],
    "neng": ["能"],
    "ni": ["你", "呢", "尼", "泥"],
    "nian": ["年", "念", "粘"],
    "nin": ["您"],
    "ning": ["宁", "凝"],
    "niu": ["牛", "纽", "扭"],
    "nv": ["女"],
    "o": ["哦", "噢"],
    "pa": ["怕", "爬", "趴"],
    "pai": ["派", "排", "拍", "牌"],
    "peng": ["朋", "碰", "鹏", "蓬"],
    "pi": ["批", "皮", "匹", "披"],
    "pian": ["片", "篇", "骗", "偏"],
    "ping": ["平", "评", "屏", "瓶"],
    "qi": ["起", "其", "期", "气", "七", "器", "齐"],
    "qian": ["前", "钱", "千", "签", "欠", "浅"],
    "qiang": ["强", "墙", "枪", "抢"],
    "qiao": ["桥", "巧", "敲", "乔"],
    "qie": ["且", "切", "茄"],
    "qin": ["亲", "琴", "勤", "秦"],
    "qing": ["请", "情", "清", "青", "轻", "庆"],
    "qiu": ["求", "球", "秋", "丘"],
    "qu": ["去", "区", "取", "曲", "趣"],
    "quan": ["全", "权", "圈", "劝", "泉"],
    "que": ["却", "确", "缺", "雀"],
    "ran": ["然", "染", "燃"],
    "rang": ["让", "嚷"],
    "ren": ["人", "认", "任", "忍", "仁"],
    "ri": ["日"],
    "rong": ["容", "荣", "融"],
    "ru": ["如", "入", "乳", "儒"],
    "ruan": ["软"],
    "san": ["三", "散", "伞"],
    "se": ["色", "涩"],
    "sha": ["啥", "杀", "沙", "傻"],
    "shan": ["山", "删", "闪", "善"],
    "shang": ["上", "商", "尚", "伤"],
    "shao": ["少", "烧", "绍", "稍"],
    "she": ["社", "设", "舍", "射"],
    "shen": ["身", "神", "深", "什", "审"],
    "sheng": ["生", "声", "省", "胜", "升"],
    "shi": ["是", "时", "事", "十", "使", "市", "式"],
    "shou": ["手", "受", "收", "首", "守"],
    "shu": ["书", "数", "属", "树", "输", "熟"],
    "shui": ["水", "谁", "睡", "税"],
    "shuo": ["说", "硕"],
    "si": ["四", "思", "死", "司", "似"],
    "song": ["送", "松", "宋", "颂"],
    "suo": ["所", "锁", "缩", "索"],
    "ta": ["他", "她", "它", "塔", "踏"],
    "tai": ["太", "台", "态", "抬"],
    "tan": ["谈", "探", "弹", "叹", "坦"],
    "tang": ["堂", "糖", "唐", "汤", "躺"],
    "te": ["特"],
    "ti": ["体", "提", "题", "替", "踢"],
    "tian": ["天", "田", "填", "甜"],
    "ting": ["听", "停", "庭", "挺"],
    "tong": ["同", "通", "痛", "统", "童"],
    "tou": ["头", "投", "偷", "透"],
    "tu": ["图", "土", "突", "途", "兔"],
    "tui": ["推", "退", "腿"],
    "wai": ["外", "歪"],
    "wan": ["万", "完", "晚", "玩", "碗"],
    "wang": ["王", "往", "网", "望", "忘"],
    "wei": ["为", "位", "未", "味", "微", "围"],
    "wen": ["问", "文", "闻", "温", "稳"],
    "wo": ["我", "握", "窝", "卧"],
    "wu": ["无", "五", "物", "务", "误", "屋", "舞"],
    "xi": ["系", "西", "喜", "习", "细", "希"],
    "xia": ["下", "夏", "吓", "霞"],
    "xian": ["现", "先", "线", "县", "显", "险"],
    "xiang": ["想", "向", "相", "象", "像", "香"],
    "xiao": ["小", "笑", "校", "消", "效"],
    "xie": ["些", "写", "谢", "协", "鞋"],
    "xin": ["心", "新", "信", "欣"],
    "xing": ["行", "性", "星", "型", "兴", "醒"],
    "xiu": ["修", "秀", "休", "袖"],
    "xu": ["需", "许", "续", "徐", "须"],
    "xue": ["学", "雪", "血", "穴"],
    "ya": ["呀", "压", "牙", "亚"],
    "yan": ["眼", "言", "演", "验", "严", "烟"],
    "yang": ["样", "养", "阳", "杨", "洋"],
    "yao": ["要", "药", "摇", "腰", "咬"],
    "ye": ["也", "业", "夜", "页", "爷"],
    "yi": ["一", "以", "已", "意", "义", "议", "衣"],
    "yin": ["因", "音", "引", "银", "印"],
    "ying": ["应", "英", "影", "硬", "营"],
    "yong": ["用", "永", "勇", "拥"],
    "you": ["有", "又", "由", "友", "右", "游"],
    "yu": ["与", "于", "语", "雨", "鱼", "玉", "遇"],
    "yuan": ["原", "元", "远", "员", "院", "愿"],
    "yue": ["月", "越", "约", "乐", "阅"],
    "yun": ["云", "运", "允", "晕"],
    "zai": ["在", "再", "载", "灾"],
    "zan": ["咱", "赞", "暂"],
    "zao": ["早", "造", "遭", "糟"],
    "zen": ["怎"],
    "zeng": ["增", "曾", "赠"],
    "zha": ["炸", "扎", "渣", "闸"],
    "zhan": ["站", "展", "战", "占", "粘"],
    "zhang": ["张", "长", "章", "掌", "涨"],
    "zhao": ["找", "照", "招", "赵", "着"],
    "zhe": ["这", "着", "者", "折", "哲"],
    "zhen": ["真", "阵", "镇", "针", "震"],
    "zheng": ["正", "整", "证", "争", "政"],
    "zhi": ["只", "知", "之", "直", "指", "至", "值"],
    "zhong": ["中", "种", "重", "众", "终"],
    "zhou": ["周", "州", "洲", "轴", "粥"],
    "zhu": ["主", "住", "注", "助", "著", "祝"],
    "zhua": ["抓"],
    "zhuan": ["转", "专", "赚", "砖"],
    "zhuang": ["装", "状", "庄", "壮"],
    "zhui": ["追", "坠"],
    "zhun": ["准"],
    "zhuo": ["桌", "着", "捉", "卓"],
    "zi": ["子", "自", "字", "资", "紫"],
    "zong": ["总", "宗", "纵", "踪"],
    "zou": ["走", "奏"],
    "zu": ["组", "足", "族", "租"],
    "zuo": ["做", "作", "坐", "左", "座"],
    "nihao": ["你好", "你号"],
    "nihaoma": ["你好吗"],
    "xiexie": ["谢谢"],
    "zaijian": ["再见"],
    "duibuqi": ["对不起"],
    "meiguanxi": ["没关系"],
    "qingwen": ["请问"],
    "qingwenyixia": ["请问一下"],
    "keyi": ["可以"],
    "haode": ["好的"],
    "haoba": ["好吧"],
    "haoma": ["好吗"],
    "shide": ["是的"],
    "bushi": ["不是"],
    "meiyou": ["没有"],
    "zhidao": ["知道"],
    "mingbai": ["明白"],
    "xianzai": ["现在"],
    "jintian": ["今天"],
    "mingtian": ["明天"],
    "zuotian": ["昨天"],
    "shijian": ["时间"],
    "shenmeshihou": ["什么时候"],
    "zaiganshenme": ["在干什么"],
    "wozhidaole": ["我知道了"],
    "womingbaile": ["我明白了"],
    "womendou": ["我们都"],
    "woyao": ["我要"],
    "woxiang": ["我想"],
    "woxihuan": ["我喜欢"],
    "wokeyi": ["我可以"],
    "nide": ["你的"],
    "wode": ["我的"],
    "tade": ["他的", "她的"],
    "women": ["我们"],
    "nimen": ["你们"],
    "tamen": ["他们", "她们"],
    "dianhua": ["电话"],
    "shouji": ["手机"],
    "diannao": ["电脑"],
    "wangluo": ["网络"],
    "xiaoxi": ["消息"],
    "wenjian": ["文件"],
    "xiangmu": ["项目"],
    "gongzuo": ["工作"],
    "xuexi": ["学习"],
    "shenghuo": ["生活"],
    "zhongguo": ["中国"],
    "zhongwen": ["中文"],
    "yingwen": ["英文"],
    "shurufa": ["输入法"],
    "hongmeng": ["鸿蒙"],
    "kaiyuanhongmeng": ["开源鸿蒙"],
    "kaiyuan": ["开源"],
    "kaifa": ["开发"],
    "ceshi": ["测试"],
    "wenti": ["问题"],
    "jiejue": ["解决"],
    "fangfa": ["方法"],
    "gongneng": ["功能"],
    "xitong": ["系统"],
    "yingyong": ["应用"],
    "shezhi": ["设置"],
    "jianpan": ["键盘"],
    "jianpanmoshi": ["键盘模式"],
    "houxuan": ["候选"],
    "cihui": ["词汇"],
    "yuyin": ["语音"],
    "shouxie": ["手写"],
    "biaoqing": ["表情"],
    "jiantieban": ["剪贴板"],
    "bangzhu": ["帮助"],
    "huanying": ["欢迎"],
    "zhichi": ["支持"],
    "chenggong": ["成功"],
    "shibai": ["失败"],
    "queren": ["确认"],
    "quxiao": ["取消"],
    "baocun": ["保存"],
    "shanchu": ["删除"],
    "fuzhi": ["复制"],
    "zhantie": ["粘贴"],
    "quanxuan": ["全选"],
    "qingkong": ["清空"],
    "fasong": ["发送"],
    "shoudao": ["收到"],
    "lianxi": ["联系"],
    "huiyi": ["会议"],
    "tongzhi": ["通知"],
    "dizhi": ["地址"],
    "mingzi": ["名字"],
    "youxiang": ["邮箱"],
    "mima": ["密码"],
    "anquan": ["安全"],
    "yinsi": ["隐私"],
    "bendichuli": ["本地处理"],
    "shenduse": ["深色"],
    "qianse": ["浅色"],
    "zidong": ["自动"],
    "zhengzai": ["正在"],
    "shaohou": ["稍后"],
    "mashang": ["马上"],
    "yihuir": ["一会儿"],
    "xingqiyi": ["星期一"],
    "xingqier": ["星期二"],
    "xingqisan": ["星期三"],
    "xingqisi": ["星期四"],
    "xingqiwu": ["星期五"],
    "xingqiliu": ["星期六"],
    "xingqitian": ["星期天"],
}


ASSOCIATIONS: dict[str, list[str]] = {
    "你": ["好", "们", "的", "在", "是"],
    "你好": ["！", "，很高兴认识你", "，请问有什么可以帮你"],
    "我": ["们", "的", "是", "想", "在"],
    "我们": ["一起", "可以", "需要", "已经", "正在"],
    "今天": ["天气不错", "有时间吗", "下午", "晚上", "工作"],
    "明天": ["见", "再说", "上午", "有空吗", "继续"],
    "好的": ["，谢谢", "，没问题", "，收到", "，我知道了"],
    "谢谢": ["！", "你的帮助", "理解", "支持"],
    "可以": ["的", "吗", "，没问题", "试一下"],
    "请": ["问", "稍等", "确认", "查看", "联系我"],
    "输入法": ["设置", "键盘", "词库", "功能", "测试"],
    "OpenHarmony": ["输入法", "应用", "开发", "系统"],
}


STROKES: dict[str, str] = {
    "h": "一二三土王工干于天无开平正左石百可本世古占",  # 横
    "s": "丨中十丰甲申由田旧目且日早上止",              # 竖
    "p": "丿人八入千午牛生禾白自向后",                  # 撇
    "n": "丶六文主立方义广门心火米",                    # 捺/点
    "z": "乙了子也飞九几马与习书民",                   # 折
    "hs": "十下上正工土王五可古右石", 
    "hp": "厂在左有百友存布", 
    "hn": "大天太犬木本术末未", 
    "hz": "七屯车东巨牙", 
    "sh": "口日目田由甲申中虫", 
    "sp": "川儿北非顺", 
    "sz": "山出击凹凸", 
    "ph": "人八入乂父今令会全", 
    "pn": "八人入分公六", 
    "ps": "川州顺", 
    "nh": "之文方主立", 
    "nz": "门心必永", 
    "zh": "乙九几飞风凤", 
    "zs": "也子孔孙", 
    "zp": "马张弓弗", 
    "hsh": "王正五古可石百", 
    "hsp": "土士干千午牛生", 
    "hss": "口日田目由甲申", 
    "hsz": "山击画", 
    "phn": "大天太木本术", 
    "pnh": "会全金合", 
}


ENGLISH_WORDS = """
a about after again all also am an and any app are as ask at back be because been before best better big build but by can change check code come could create day default delete do down each easy edit else end english error even every example feature file find first for from function get give go good great had has have he hello help her here him his home how i if in input install into is it its just key keyboard know language last like line list little local long look make many may me method more most my name need new next no not now of off on one only open or other our out page panel people please project put read real right run same save say see set settings should show simple so some start state still string support system take test text than thank that the their them then there these they thing think this time to today try two up use user very want was way we well were what when where which who will with work world would write yes you your
""".split()


def gb2312_hanzi() -> list[str]:
    result: list[str] = []
    for high in range(0xB0, 0xF8):
        for low in range(0xA1, 0xFF):
            try:
                result.append(bytes((high, low)).decode("gb2312"))
            except UnicodeDecodeError:
                continue
    if len(result) != 6763:
        raise RuntimeError(f"Expected 6763 GB2312 Han characters, got {len(result)}")
    return result


def build_char_index() -> dict[str, str]:
    groups: dict[str, list[str]] = defaultdict(list)
    for char in gb2312_hanzi():
        readings = pinyin(char, style=Style.NORMAL, heteronym=True, errors=lambda _: [])
        if not readings:
            continue
        for reading in readings[0]:
            code = reading.lower().replace("ü", "v").replace("u:", "v")
            if code and char not in groups[code]:
                groups[code].append(char)

    # Put high-frequency characters at the front while preserving full coverage.
    for code, preferred in PHRASES.items():
        if len(code) > 6 or code not in groups:
            continue
        chars = groups[code]
        priority = [item for item in preferred if len(item) == 1 and item in chars]
        groups[code] = priority + [item for item in chars if item not in priority]
    return {code: "".join(groups[code]) for code in sorted(groups)}


def q(value: object) -> str:
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def render(output: Path) -> None:
    char_index = build_char_index()
    lines = [
        "/* Generated by tools/generate_lexicon.py. Do not edit manually. */",
        "export interface PinyinCharEntry { code: string; chars: string }",
        "export interface PhraseEntry { code: string; words: string[] }",
        "export interface AssociationEntry { text: string; next: string[] }",
        "export interface StrokeEntry { code: string; chars: string }",
        "",
        "export const PINYIN_CHAR_ENTRIES: PinyinCharEntry[] = [",
    ]
    lines.extend(f"  {{ code: {q(code)}, chars: {q(chars)} }}," for code, chars in char_index.items())
    lines.extend(["]", "", "export const PHRASE_ENTRIES: PhraseEntry[] = ["])
    lines.extend(f"  {{ code: {q(code)}, words: {q(words)} }}," for code, words in sorted(PHRASES.items()))
    lines.extend(["]", "", "export const ASSOCIATION_ENTRIES: AssociationEntry[] = ["])
    lines.extend(f"  {{ text: {q(text)}, next: {q(items)} }}," for text, items in ASSOCIATIONS.items())
    lines.extend(["]", "", "export const STROKE_ENTRIES: StrokeEntry[] = ["])
    lines.extend(f"  {{ code: {q(code)}, chars: {q(chars)} }}," for code, chars in STROKES.items())
    lines.extend(["]", "", f"export const ENGLISH_WORDS: string[] = {q(ENGLISH_WORDS)}", ""])

    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"Wrote {output} with {len(char_index)} syllables and 6763 GB2312 Han characters")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("entry/src/main/ets/data/LexiconData.ets"),
    )
    args = parser.parse_args()
    render(args.output)


if __name__ == "__main__":
    main()

