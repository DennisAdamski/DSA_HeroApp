import 'package:dsa_heldenverwaltung/domain/hero_rituals.dart';

/// Vollstaendiges Vertrautenmagie-Preset fuer heldenspezifische Ritualkategorien.
const HeroRitualCategory kVertrautenmagiePresetCategory = HeroRitualCategory(
  id: 'vertrautenmagie',
  name: 'Vertrautenmagie',
  knowledgeMode: HeroRitualKnowledgeMode.ownKnowledge,
  ownKnowledge: HeroRitualKnowledge(
    name: 'Vertrautenmagie',
    value: 3,
    learningComplexity: 'E',
  ),
  additionalFieldDefs: <HeroRitualFieldDef>[
    HeroRitualFieldDef(
      id: 'tierart',
      label: 'Tierart',
      type: HeroRitualFieldType.text,
    ),
    HeroRitualFieldDef(
      id: 'ritualprobe',
      label: 'Ritualprobe',
      type: HeroRitualFieldType.threeAttributes,
    ),
    HeroRitualFieldDef(
      id: 'erschwernis',
      label: 'Erschwernis',
      type: HeroRitualFieldType.text,
    ),
  ],
  rituals: <HeroRitualEntry>[
    HeroRitualEntry(
      name: 'Dinge aufspüren',
      wirkung: 'enc:3:B7+5uwkAQfH3G4fwU3cLKrksX8xlEZAV+1mjMZU/7WAdi3Wfvb8+t38VutGgM1OCuh4+yA9wQBJn5SXTj5okQS2WUmNZ5onPYTN1TB4Z9B6pDCslr6ffqDTXQtJkNWba8NdDcTzkhAdh3Xj3jyjU3Dush5N/9LFKnooN24hddhBz43cyxyyb4J1WCIsm/SR+2xeYgcOb72M9e5jTu49QX8XAdVooW5lKfrfYqTLfxwnKyo7tGjQmzyfq8kdylJppvOAttiboo6deKPTw+YyY+7pFF/q0uRbKiznEpNQr/gRFJOy/O7609i+6EG7sBg1bJfWx8hfltem4NJFX0mJlDqoWpTv0iOniI9Aun7u03d4qHHnkdvxDdw7tSNUmh62AjJYc1AXis3qLZS1Xqa4INWDVnL61kMrxmShtrtsb8KQatjXHS36xhNCrxw6QXHk5Nqp+oq/B+uy9yNMvzG+Q+FiNqq2o5hgFVvMEVRhlWto=',
      kosten: '3 AsP',
      wirkungsdauer: 'RkP* SR',
      merkmale: 'Hellsicht',
      zauberdauer: '7 Aktionen',
      zielobjekt: 'Einzelobjekt',
      reichweite: 'RkW in Meilen',
      technik: 'enc:3:YJ8Ge+tqQZ8MyzePD7vq4P8NJKRkdt7q7tWVM6s8ZI82xRdqNuybSh0mvDN56l7dfvuxiaExHZQa3pScBFXDH80NJAtJAZaFvA6vCg4A0JWRHuD6ju8i13lFQwHpIMDXVnPk8h0+dexuh9R0MkK+mwZXqFmGiiUBbFDkTicBHhrZgqi0iady9LUka2HLSnN+cqOVJNe1AB1deTRR3ID5Xd8/SdTb2JLTdMttFxg+hoFqBT3bhPEypLM/7NwoEHRvBd1zEt9ycmYBLt20UoDoy02NGQ==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['KL', 'IN', 'IN'],
        ),
        HeroRitualFieldValue(fieldDefId: 'erschwernis', textValue: '+ Mod.'),
      ],
    ),
    HeroRitualEntry(
      name: 'Erster unter Gleichen',
      wirkung: 'enc:3:W0pynIRy6XWoQgvJlyGhyWve5VfC/F6/qCKiW7PrdqLsWH7URo4Zvb57e/2Hjr7SpVjkDVVtR4psr9ETaxzO/bAz+fVY4Jy2OR8Q0xvZsTmodmL3bf9sY752k5gKHysjbeG+y9Jlc5m4ZTzc9vxoeVIkTBHjFRu0qinlv0sbzelFu2UlPUx+tcg9YbhyuKBLU39wuUi0KHJ4C/o5NsBztF2t0xSJaa/4K8odE4DErDElsEcMQYM8l00re/foPiKnnSaEvLEhCNZ5Mx+9E93TZBPA9bEkkhTMlK9mOQp/UedYYFcBqGWefwhOHWd3sz85fSG4DFkSDJW6c+WvG9meghboNALYMzrqYIRUFzOV5G1EDA0Arz9XUqCQS6GVOef0BOuaJyZ1YwXP2OyQDBJN3irIdhxdJ0GoyMFd+UORvKFwTRzFCDjmtPQw3cZLID8hF1Ogq/riaYwLWNgltVLXL8N9GCsv35N899HxTf3o/8gUDVJPVlF7JIGrCSEbOHYzKEmqbm/B52H1X5fjdNdzAMUl7lgAzNBs757SqywtB6/0OPw9JUQp',
      kosten: '5 AsP',
      wirkungsdauer:
          'Das Tier trollt sich und zeigt für mindestens RkP* x 2 SR keine '
          'Angriffslust gegenüber der Hexe und ihrem Vertrauten mehr',
      merkmale: 'Einfluss',
      zauberdauer: '2 Aktionen',
      zielobjekt: 'Einzelwesen',
      reichweite: '3 Schritt',
      technik: 'enc:3:YEwuygdTNFJuofIlt0WFl6Hz9VGqVcYIaf4cMbLkooQIPDW6xQLtc1T5BTBeFPErTmfJAhPwn0Yon19kfQZULXTQELpUY90wp9gXXT1G/EKB+2bEsGokzgOD4ruYii8b3n7BeePhuGTtzpUHoMziLA==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['MU', 'MU', 'CH'],
        ),
        HeroRitualFieldValue(fieldDefId: 'erschwernis', textValue: '+ MR'),
      ],
    ),
    HeroRitualEntry(
      name: 'Hexe finden',
      wirkung: 'enc:3:5b70wD9LPm3z7RSOPlXjQshmJ1ISH521r5o+vIC27lWywuG0vgRqsd4/3fT0u2yy2QvyxM3H1QipxPMRqNwyE/xENUzjsEWtTQVMOvhGITGkOZTHDKEd4kdEkxUbbLvn2AddKmx6BrzmSgrtdZIaRf68JGA2zG9qver8kNCULLVShsq0QVb1YaIn/4o2yuo/fW5aSGkfaq3bvV0GSLcAjD5St1JDfZX9sPKSjXbH/dGkJTLZajCl9vkLEUYRFVASV+NipR1WEM72KPLUU5Xh1wA9Nzr0SlJYhP8v8EclmyjizjmBSG/lhHqWnIrcLBuccDSo19G/LoQdT9JLsuiJgpsTucYieBvn6qWa4KcCtF9SRHjwQbqacTkrIasF02Gzqx+xtaUqAJrZLP7yo0LLfy0HbnZ1KfotnEQhWqlOKJQn1GVaVdS/oZg+4opVL7KPti6pWEdgTXRleL5zD6DUw0MjLJ+k0RC2rC3WAbh6vto3usb8azcQQTuLjJqJgTeTRLsV0lkKN0KSc8CrjKdBKLShuU7mW6LdYv9BdSvMbMM8ZALV82qlMLkpkJKjYwOcvTQU/8aZ/GvJKxSw5pkSpIHdTf7ofxRMEdqTCRUZGS/+Audwwko/D9520dxsMLDUXU+JWzPdKZpFZBayzBvg2Jzo3hWnkvGEqHm/wR2QDROZF/JIch3gPJx52vHbFNQ0d0/Ah8+Lfq1dVpbCJ/ZawQ/5SgxKUN7fGuyWtMM2hkyA/rvqLS5YpPXaGOLJ',
      kosten: '2 AsP',
      wirkungsdauer: 'RkP* SR',
      merkmale: 'Hellsicht',
      zauberdauer: '5 Aktionen',
      zielobjekt: 'Hexe',
      reichweite: 'RkW in Meilen',
      technik: 'enc:3:ycHPpMhfq8+RS8/XmZD4nsM30iorgKGNXAAUGHEopRcBj3W6V9RbMMHdKNK7o62Cxam7g7inJu7y0e8hSzik0zAqqgfF3J/kN2E7KjbQ3bDQBCL88Uy27vTj3aPVxWLjdHkTZmFOLOvrQmk+CVDdMR/y9HSBd93EnbRnEVVV2A==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['KL', 'IN', 'IN'],
        ),
        HeroRitualFieldValue(
          fieldDefId: 'erschwernis',
          textValue: '–7, pro Meile Abstand um 1 erschwert',
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Krötengift',
      wirkung: 'enc:3:T0kNM+yCfRSJzx9DgVTICRVqt52aI+E+QRJWT9S1u6wT/VEzj+PpQJ/zEILk6x/1emyWNlyAC3H20NejaGkH+gtq/fMFARpJRxte+nrHCpGuNhzPpnHeGgHK72HJXnvsUjYM5wvXYowjHxzbQ1WBROVuTuOtw7wO9hHEHGMpAgYgtJ//i0NSy0mrKjtYzpvJ7HuIdQamF6+H/jIg6DKgTyo7eM5fOHT4DBXIppDmq7z4RTZffI/km1yotPFPp3Ys4mL345pay7m6eNzS8JfMc+sb2cGTgMhjG7OFnF2K2T27yBdGPIe121B4XWtGZO0VT7tqX367NzK12foPQqfirD7Gqe0OCTVrU96f2ZkeAqiJn/u8xKkSowYC7JIwClLynsGhwHK+ubv18i3wA179ZSWE5prw1Ymu4qmlMs/Njy8E0O+p1ZfOObyWxRr/oPXriiTAzu7BxYFWlSlbs2jqkY2dkXQrgMG3ZVO62GC4C4tGgn1b+nIkx4g6cV46zMofV85A4QXli1siy5lyF2T/Jt8=',
      kosten: '4 AsP',
      wirkungsdauer:
          'Das Hautgift bleibt RkP* KR magisch geladen, die Wirkung der '
          'Krötenhaut hält bis zur Heilung oder dem Brechen des Zaubers '
          '(permanent)',
      merkmale: 'Form',
      zauberdauer: '2 Aktionen',
      zielobjekt: 'Einzelwesen',
      reichweite: 'Selbst',
      technik: 'enc:3:QmUbzMx/NLkwanevG0FS2nYqIgtR6ptdhiSlIhfVfnqN/balk4ie0zeGvgeff3JNmWq0yYVHSqE7yx3ob71idg4yC1M2IRjDzXHaj01Rpc0gOuXLxmvTEyJhXeOuNkq/Oc2TSTpDRw==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Nur Kröte'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['IN', 'CH', 'KO'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Krötenschlag',
      wirkung: 'enc:3:pYRD1C+uoN+/uVgyF1QgYKc3ZudB3sQosVo10XjIHUYNWpWiQt7aOtQ/BX7NZE9cpy25hQZukuKeUG/2tx8LjI5HQCMX6Yd9gVO6RrI7oAaNMl5TilWVoYBo1C6tHdQlcOF/eKQNO067lVhpMiKv4IY4YNLSy0CD+BGtHs3xDCt9Z8rqKh7h+w5imv9tzrjxS0by7AmsIC9kBecISkadMmwNqg1IL8lQw8Wu5rIPT07Xj7f4ZuxLZ0WD4bsGbflwVDUWEmN1JlhqQgdeGbUffGKk7W0Ht2eD3fLe+3kvF01p5WEfeBeaeIbhcM2Aujaq2FjNQb237AVhkPl8G3kzu2ON95Mp3N3J76J0sswgoa1axaC/8nlvXosJsTckCBTdhmbT2X96t7SMcqCy5cgdaAbcXE1CgzsjI+vl6IJgaKR3DqJSTdOStfn7DVcM+ARY5tZyS/UIjnak/xzC1PlGjU2b5QIxwbFY3Wa2C1JwejyaGN7r2cHSS7bHDnvakR2wJNhGxq3Z+puSTrlM/YdRgOXzCBN6rQD4Y2PZD2mcwhMMcZXoy2vZNEEydiYoq2/yrzw3WDfFSLF7ddz5UZWLIIRCs1Eluy05rAi8gTk2bMnvmyS3IOmKwQ==',
      kosten: 'Alle AsP, siehe oben',
      wirkungsdauer: 'Augenblicklich',
      merkmale: 'Schaden',
      zauberdauer: '2 Aktionen',
      zielobjekt: 'Mehrere Einzelwesen',
      reichweite: 'RkW/2 Schritt',
      technik: 'enc:3:thBSO+EMmazm4lt6LnTBNys+ce/Xj2o63ARL/RBl/vLbWxHAH3I73icgF+Pt9CHgbJk7F084wz3pECzi5QfubpBaG6M4vRPakQhPA4t2KEtSKgroXlZxKBdqU8opafOYGZltlXa3QVzwzXCawNcCCw==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Nur Kröte'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['IN', 'CH', 'KK'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Schlaf rauben',
      wirkung: 'enc:3:RMJpixjVXm54CkBMTf2HRimsidRKXBbH2qUHWnFmN5nZWOSwcctNoGniCv4HnyxI/3yS9+E3cEQwEc/YQriVdTvo388TQTrARlwpafh7A4YoEjajTIYUoe9p76dxJezwSuUYrYfvbqbz0Feu3qc3KvoO1IY2JSAXbB0rJGFzpfEnLb5KwAVQLOKzgUXBIbc18a2hEI+mf69ebPtpUlgs2FpQHxT/KWdIryFhDFgo3olnIUSwYJ363ExNSxX191rEGKmmeYZCKcssNc+QgxPGBpTfT20UJ8WEuw4seUgQbBMke4isa6yyPfnqk0c7pt8m32YCWvEAdJCZDULJtO5XpXN+o8E1+skNikaTnt8EmnWD+0jZtX3jyvz7L/k+4qf0ZiyGnfrDt/Vl171gtyzMColrgMllPQ/l0cCzBKw8idmCizmkd9zkG5w4tJl0IHYBqyJfuSk+g5yniKgxaqDcrMRuh6rP5gG+D3ugMQrjp6SFK4scqhGlDQ7UuO/qnHhh9T3GRQJLHItiZ/1e9SuLi/ijIFCEbVo1I/rez2pM3lkcLy2oYZ4JyuZWgHTYea4niik=',
      kosten: '1 AsP',
      wirkungsdauer:
          'Der Raub dauert längstens RkP* SR, der Entzug hat natürlich '
          'augenblickliche Wirkung',
      merkmale: 'Einfluss, Verständigung',
      zauberdauer: '5 Aktionen',
      zielobjekt: 'Einzelperson',
      reichweite: 'RkW Schritt',
      technik: 'enc:3:wTay2j+Wb+4L7n0hsRgHdKwxL99EfSRaJSUExdi+cyrkKimQ4Yz2KaPrufFrFdmQGovc76dnNFm5QWpyEONXjqkiH+C/kZYxG307EtS9pJzda8ZUbIVMBOFOnVTO/9BfY2OWW0ah+yb7bjUlmNwbEf0xI7ZLwFcun4KWOu6wmZRIAFoiftK6YL6I0nbx8g==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['KL', 'IN', 'KO'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Stimmungssinn',
      wirkung: 'enc:3:buffdb7cTwZLSF4s654IftDseLjU5JusRo+ypRzh0wI0dl0kCrUI1KDAcgpxDinGENJbFegpgng1r8P5rDjyvlPG1jBU6HeKJrB7SuP3GkAme74i+WdsOUI14Yoj4/RhN7mRm15Bj5HAA/exuxR11dtKdhAGGtFX6kcLZjPm5kdmIsqY+58Qw9Dvf5GZtP25kBVgLqr/ir8lTyEW+ULX7mmuh+GT/YYZo8u0izf68F8x2baif5fuVhETZXB5krwlblp/pVSGC59E1tR25e2/CZsU7vQRI/SkIzpeYU+I+GT/cVZeje4roDFmd3NrQ12S17K1AVtw7q0ZStwtjdW+EWoF6/YUzS+/Ynho6crpQVUOpTegGpjHXauaJ2YUSMOedX94FQtCdCSF/f7AX+lTMMqeR+PQAD8VzVn/+T6/qMZ6qZOHcl05F+b0sS4vMVawffm1m41iEAC7yGNobzJSA4d/ML2x+4fCqXwpUKaDkblwI7SUkN0YX/JreJMqWoSVMGtTXDU=',
      kosten: '2 AsP pro Spielrunde',
      wirkungsdauer:
          'Nach AsP-Aufwand, maximal RkP* des Vertrauten in Spielrunden',
      merkmale: 'Hellsicht, Verständigung',
      zauberdauer: '2 Aktionen',
      zielobjekt: 'Einzelperson',
      reichweite: 'RkW in Schritt',
      technik: 'enc:3:JJ2wcZ5vK+X7Vu1ppmwl4Uvu38S7qwZUE0Fsw6uUVkzcR824ZrcrJotNvIW2TYYgNNBA+mqpIIEVkOmL3n8HfUS9FgGQl4wlkS0DJ2r2MzzYXivv0J3N5wvfl67hnDD1cg==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['IN', 'IN', 'CH'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Tarnung',
      wirkung: 'enc:3:inwyTE7YgOI3IZGrnhstk5i5fJzdlD6l+ko15QXHF3P4z9ONRhWG/6RHoJBIwuEMROcJkVxrpaIwkl5bibsZ4GzeHfyEKhl1tIrDnwKyV7Idk64rpkijPPSsTu3Jyh3d+nP/aV3n/i7fTXn2zShdXJjIKOFZlYIoJWWp+pUtBylztMuFoiGhTVV27+eaJ6qXVgw7O+ziy9o3SN8Qz2Ut40L6Xw==',
      kosten: '2 AsP',
      wirkungsdauer: 'RkP* in SR',
      merkmale: 'Illusion',
      zauberdauer: '1 Aktion',
      zielobjekt: 'Einzelwesen, freiwillig',
      reichweite: 'Selbst',
      technik: 'enc:3:ywTq39PlOZPAglMKRbEKJ9SFEcolTVTen2c9BzQd8Q9z/uRncsSXl0toConS2i+WA3UHFVFfod7TGay2ocaBWRypttdeGiMvqNi57VCFza8WqssAaWSzzmXFmVe1',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(
          fieldDefId: 'tierart',
          textValue: 'Kröte, Schlange, Spinne',
        ),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['IN', 'IN', 'GE'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Tiersinne',
      wirkung: 'enc:3:FqQDqLJJymKhayLHgiYOgyNyaXWCJiQqDkv7+0gyYb+/LWrEsMlAaDwkfbvDi9gvSRX31TEDrNMGKJKWMVlBXXhq1WcQFe5HgZuOgAivbLwsclXHppiCIIHafUa4JVM8DVkU+XMdL1x+aAbc8K8rZErPDT7aan7VYvvvOfnF+lvYrtnfVwhK8cBqX6fErKwMm3XbtxIOx2N++wmw0vNTopfVcEd16TvQtvCFCeZzysRcvGCf6XlsmdGviFG1Vst9n9G7lgOXPO6SnmeyDsJherWr80g=',
      kosten: '3 AsP + 2 AsP pro Spielrunde',
      wirkungsdauer: 'Nach AsP, max. RkP* SR',
      merkmale: 'Eigenschaften, Verständigung',
      zauberdauer: '5 Aktionen',
      zielobjekt: 'Hexe',
      reichweite: 'Berührung',
      technik: 'enc:3:/X75htOb5sL1hVXk55lC+sGKKM9R4iXAXRW/dAPheKGIEIoIf7XCZbtbRv7ZOKnjJZBY6BOxxLC+qKDhlaKybIHzyT1qTYKdhtANOOROM+GZARk4bs8jxAe60g3ZoG3fKucih+ztZBx6mYnqRmFyfNrW5hCM9h7aRp97crr/pidhGMM=',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['KL', 'IN', 'IN'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Ungesehener Beobachter',
      wirkung: 'enc:3:hA7Do6Kmw8aL8QZ1P8k8tu5KLGma9Ar6Z8m69v2UzDGjZzbV2iTwdlKGrL4EKlWkE28TvrSX32Tv0tqUcuiy/1FMQlRNscuK4Zxq78lYvJtnjJlQsR3K4fFpgrN1G5HFieE/7KqKYhvtuNWEfwMG7iq8OH4dOIWrR6Z1WB6FpODpYacFxCWDOsUPBP8UDvmviWub3jXhASkHeWv8+fKc24a49QXj30a957yexW50ia9oDg8e+LHT4VLquL/VnQrlDGdkhZz83EUSzWvIfOJ6uo23aikRnmwdbJVtbnyz3+mvHzbJhdp51NSfH1N0i9wz0fFtK5839S/Mc2tDn9dWoMXoSftZxqH+Cm1VKRpyMfJsTfxSLlwohICzrwbE+2PlaSVueBUhHI9pOEwTsViu4alAxQRWhPm2IqtMBKgDtJwN/YbQqbl2VFexBlZQYAE7/BF2obmD+eDFdFb4GwE9aubYe/GWCILTsIPB3CDQ8c0sN/0dswz0PdFWVY4KADA2psgU4xDiNZY+57T9dWp4g8NghQFBtzS0P33YkY7qEUBGoT7xjI6OnVxrjJk0Anv+JJ7MeL9RW1V2WLcRim4ZO5omIWblloj/1N9JUoc25M2Hr7Mut467nTWZEVCkoyF6YDDQl8X8vvb5/MOl+sKBYHDb1w2geowP/OUQRelTmxaxwAIOzcfpbV9YiSPuOo+raOtnumRh8nNiDOVmGU5CPO/ugasjzvjy1etigwzpAiCjMJzd+syeEiwIIFfEk/5VldBY2vQMcKwhKkt2+7ZHMzMfzmpxI27E6Qs6NJOXIcKFq19/QQlWC2bNfbSphvWXRpdYjayLAUs3JQ==',
      kosten: '7 AsP',
      wirkungsdauer: 'Maximal bis zum nächsten Sonnenauf- oder -untergang (A)',
      merkmale: 'Verständigung',
      zauberdauer: '5 Aktionen',
      zielobjekt: 'Hexe',
      reichweite:
          'Der Vertraute kann sich maximal RkW Meilen von der Hexe entfernen',
      technik: 'enc:3:cY0l5gjX0naCkkg1eCH6IDXenI7BC9i6aIVGsNZebRbgvKo66OinDTvPe8EbzlVU1NZL5wlejgj8nxyP2/a2JUssdN+zloOy7FSBilt9hrYkgb5aiJ/GqLVoNbu5P4dIs+M=',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['IN', 'IN', 'CH'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Wachsame Augen',
      wirkung: 'enc:3:XCRBrQYrrPthJ1FL6WroBzqNDFUsI0yS8cPC1NtJSP5EiuwHwZQuPVf6F5B1QGWS0SuXs26Qb9jQGj8NtlaSom15Dl0iTG27v6wSrtnrXR7IWXCFzhqaLQbWebnN6tmxn/C9ax74mVe7KHzZ+H1BLnxheYhFuOyLTht2pFj2whUdDcZS8csCP/tYc809LdOnNgLr8QjQu9Xaf8rEmyt+C1wAGVz67RDR4ysUloDYRLOKqMqBQwDAk7MrYHVBoIRHHjHEy5PnSNR7P/WlZV1g2Dt7Z1GYLgkOtxbr4Bnvwa+XSOWwF5tZw7j4Lhkmxp5T5BZhLbeoaf9kzdLSG7lsQvvXER0Vgfg7wprYAc8TWamV+Y+axSlUQ9SDybOxQ7EH/j0xsa75KfEot0+e2gjP8i5tqDNTS350nHJQxFkCDyLPgykI4WutIAWTJ6M9IJv90PXUKJnfHKi0X4uBlubi4zDBPG706BL14BVJhpoSzG0rkwvtu3ggKmb9FucEMkPbNB1A0Xum4rCj4mljIKjG7E7cssUZkIAUxlm6tsxkEGAD820wwNGDQXUkihxIC+BBr7XjPyQt59GZijGT+uWhJNft5f1dj05c9e4/8gFFhx/9Hsj7KFvnJoIXhvNEm1Yv+xYR5tfJ',
      kosten: '5 AsP',
      wirkungsdauer:
          'Bis zum nächsten Sonnenauf- oder Sonnenuntergang, je nachdem was '
          'zuerst eintritt',
      merkmale: 'Einfluss, Verständigung',
      zauberdauer:
          'Bis die Tiere ankommen, vergehen bis zu 3 SR; der stumme Ruf einer '
          'Kröte oder Spinne dauert ca. 15 Aktionen',
      zielobjekt: 'Mehrere Einzelwesen',
      reichweite:
          'Die Tiere strömen aus bis zu RkW x 100 Schritt Entfernung herbei',
      technik: 'enc:3:EREItDfIVABRxPS266DDen3MtiJuSocWsW9FTXoXZb8dCzHGSTvaEmWtPZzlJJgRjQS/kmFO3o/+vwNkmt1R6AVyVZUSK5ZWnLgPK08SYKKAOdYhhdbJ1IdU2aFj2gpSTs5lvTR0ZWI13oXhDLA3p9h33dwp28hgL4P9S3lrcl1h9fGplzjP1l/xF2acdxqeQqOiCmp0ZGkP4oZwTlg3CV+NN/9fNiujcFbJaZDXdfkfLwM5khII8RFRYsqqzSQyr3AcVWIHUwB2fvpgOK8=',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(
          fieldDefId: 'tierart',
          textValue: 'Alle, aber nur Machtvolle Vertraute',
        ),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['IN', 'IN', 'CH'],
        ),
      ],
    ),
    HeroRitualEntry(
      name: 'Zwiegespräch',
      wirkung: 'enc:3:4NmiAjmL/3EEbqrd6ISGAknM+Tu65JHUGxFKcR6C38vpnGOhhMVfNQo07d3/JMV5VN5t6mzgQYJI8u9vywlhDXxC9JMjjT4ODrUoNZiuWRKrcGJ/fSQ9IUPDBU7AOk79oKlyvZotbcLpDQnCBtMrOti0FWSy7FeBpMiVzUoi+7rdjTVDjhlVT987CooA0L9Yck36eRuJ9bdJdPo79oCUu5HcSoMcNqws2ewjqywfbZcr2TA2stMqhnl3NvWYtkKGX9Z959KLWkKDkynbOndJztP0iFU9jXl1E/WaOwTbnJS9HI0dVqLdbpnbr0eOm0032a+VMjc/iByS8TB6l8lp3ahhESwcQGTcfeA0O8Xe/yeBSm5smKADzcyvoR2iYEb3byoiHFvRGt2+sk6kA88s3liIXzyh0zJCc0qYGCqut1p8CNPvNND7eQndCKV8J/bh8Sw29yLe25Gy8zKhGD01Gg9odKmKuEQeQCGDq3WcfxgUXnuVcXeNqlAZ6lG0+4s0hh4Yc4j+zXEsbMQC8Ys0mEgwwWU7jrINUpyWJOBKbm4glRgV+1HTNElKhW79vlc564lRJq25+dfgFIuV6esqSKitx5ZREQCEZO/XsQTdYfTjHuRNwWc9bzlrpRAvNOv4rDHocJ8pf9W4nXMI/cgMGx0ROsQ/Hw9FoBQMWh+UNlA8P54PJtwp+J1P0dDw18h8wnhA6YriGnaz7lHirO4Yyr6JZg+UyOLTiOML0XyeX8xfpqUAK3Dt/0YWvOoUAfcvNhM4QWx17YaI5fUS76aa0W9CyLuo1D/gNw==',
      kosten: '2 AsP',
      wirkungsdauer: 'So lange die Berührung nicht unterbrochen wird',
      merkmale: 'Verständigung',
      zauberdauer: '2 Aktionen',
      zielobjekt: 'Hexe',
      reichweite: 'Berührung',
      technik: 'enc:3:6r5LtshNJ3h5tAqFjcfp9ZTzo1O2EqClVJAKLr2SpxmBSXU9VfGW3PYH/t4fgQQiQZZbglL2lmiOp5o0g7RdDlXJiSP30d4n542Y/bA41hVJmKSiXvackY4lEcgPBckxwo5cugMaoJA3mxnqVjQ+bAj9wqOuviw+mMAaig==',
      additionalFieldValues: <HeroRitualFieldValue>[
        HeroRitualFieldValue(fieldDefId: 'tierart', textValue: 'Alle'),
        HeroRitualFieldValue(
          fieldDefId: 'ritualprobe',
          attributeCodes: <String>['KL', 'IN', 'IN'],
        ),
      ],
    ),
  ],
);
