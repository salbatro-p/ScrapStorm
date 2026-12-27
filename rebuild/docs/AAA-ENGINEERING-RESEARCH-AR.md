# ScrapStorm — مرجع هندسة الإنتاج الاحترافية

هذا مرجع تطبيق مبادئ منشورة علناً من مبرمجي الاستوديوهات والمحركات، وليس ادعاء الحصول على كود سري أو نسخ ملكية فكرية. جودة AA/AAA لا تُمنح بالكلمات أو بعدد الميزات. نميز بين المطبق والمقاس محلياً والمثبت على الهاتف وما بقي.

## 1. هندسة المشروع: مكونات ذات مسؤوليات وحدود
- [Godot: Scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html) و[Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html?highlight=free). فائدة: عزل كل مشهد/وحدة، حقن المرجع عند الإنشاء، مشاركة البيانات غير المتغيرة.
- **التطبيق الحالي:** فصل Campaign والحفظ وPlayer وEnemy/catalog وWorld وHUD وEffects وWaypoint. الفصل عن مشروع v19 يمنع كتابة حفظه.
- **المشكلة المتبقية:** main.gd ما زال يجمع orchestration والتحكم والقدرات. نقل قواعد القدرات والخريطة والإدخال إلى وحدات صغيرة قابلة للتحقق تدريجياً دون كسر عقد الاستدعاء. قياس: فحص كل قدرة مستقلاً، اختبارات مسار كاملة وعدم تراجع.

## 2. المهارات والقتال
- [Epic: Gameplay Ability System](https://dev.epicgames.com/documentation/unreal-engine/gameplay-ability-system-for-unreal-engine)، [Lyra abilities](https://dev.epicgames.com/documentation/en-us/unreal-engine/abilities-in-lyra-in-unreal-engine?lang=en-US). فائدة بطاقات تعريف للقدرة، شروط التفعيل، التكلفة، التهدئة، حالات الإلغاء ونتائج واضحة مستقلة عن UI.
- في ScrapStorm الطاقة والـcooldown منفصلان عن الرسومات، الرؤية والتصادم تمنع الإصابة خلف الغطاء، الخصوم بأنماط دفاعية متعددة. يجب أن ينتج فشل التفعيل سبباً واضحاً ولا يستهلك الطاقة، والنقر والضغط المطول لا يكرر الفعل بلا ضابط. اختبار منفصل لكل حالة بدء/إنهاء/إلغاء/نفاد الطاقة/عودة القدرة.

## 3. AI وسلوك الخصوم
- [Guerrilla: The AI of Horizon Zero Dawn](https://www.guerrilla-games.com/read/the-ai-of-horizon-zero-dawn)، [Beyond Killzone](https://www.guerrilla-games.com/read/beyond-killzone-creating-new-ai-systems-for-horizon-zero-dawn)، [Epic: StateTree](https://dev.epicgames.com/documentation/en-us/unreal-engine/statetree-quick-start-guide)، [EQS](https://dev.epicgames.com/documentation/en-us/unreal-engine/environment-query-system-quick-start-in-unreal-engine).
- فائدة: فصل اتخاذ القرار من تنفيذ الحركة؛ وضع سياق واضح، وزن خيارات، تنسيق المهاجمين بدل اندفاع كل خصم معاً؛ موارد الإدراك تُراجع بتواتر مناسب.
- حالياً: آلة حالات لكل عائلة، تمهيد هجوم ثم نافذة التنفيذ والتعافي، الغطاء والرؤية وقيود التزامن، وLOD يحافظ على أعمار الحالات والحياة. الاختبارات المنفصلة 154+125+41 قبل الدمج النهائي. لا نعتبر هذا وصولاً إلى ذكاء Horizon؛ مستوى الشخصية واستراتيجية اللاعب تحتاج مراجعة مستقلة. قبول: القتال بخصوم متعددين بلا ازدحام غير منطقي، عدم إصابة خلف الجدار، اختلاف سلوك واضح واختبار مسار من دون تجهيز.

## 4. التحريك والمنظور
- [Ubisoft La Forge: Motion matching in Far Cry 6](https://news.ubisoft.com/en-gb/article/27176jslYNMPt7vBfCaRQ1/far-cry-6-how-ai-helped-animate-yaras-hero)، [Guerrilla: Traversal Mechanics](https://www.guerrilla-games.com/read/player-traversal-mechanics-in-the-vast-world-of-horizon-zero-dawn)، [Epic: Animation Budget Allocator](https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-budget-allocator-in-unreal-engine).
- الدرس: حركات استجابة واستمرارية بين الوضعيات، أولوية الشخصية القريبة، أثر المحرك وقيود التصادم على الحركة. لا ادعاء تنفيذ motion matching بلا مكتبة حركات ومعالجة حقيقية.
- التطبيق: نموذج صقر وذراع FPP أصليان، 5 clips لكل ممثل، LOD سبعة خصوم، حفظ طور الحركة عند تبديل LOD. FPP افتراضي، تغيير ناعم 0.38s مع spring-arm. 11/11 اختبار كاميرا +10/10 اختبار جديد خلال حركة فعلية 11.62 متر قرب حائط والعودة بين المنظورين. أداء التبديل الفيزيائي على Android ما زال مفتوحاً.

## 5. تصميم المراحل والقصة والتشويق
- [Valve: Publications (AI Systems of Left 4 Dead, Replayable Cooperative Game Design, Art Direction and Gameplay)](https://www.valvesoftware.com/en/publications). المبدأ: تنظيم الإيقاع بين مواجهة واستراحة واكتشاف، وإشارات بصرية مرتبطة بالهدف، لا تكرار كثافة ثابتة.
- [Guerrilla: traversal](https://www.guerrilla-games.com/read/player-traversal-mechanics-in-the-vast-world-of-horizon-zero-dawn). راعِ التضاريس والمقروئية وأماكن الاستراحة.
- التطبيق: Signal 12، خمس بيئات ذات هوية وقواعد بصرية مختلفة، عشرة فصول، مراحل تعاقب التدمير/المرحلات/الجليد/البقاء/الزعماء، اختيار نهائي. لا قصة الوعد بنجم أو محور نورا. ما يزال التحقق من المتعة البشرية منفصلاً عن إتمام مسار الروبوت. لاحقاً موجّهات مبنية على إحصاء حقيقية لزمن التعافي والتعثر، دون استخدام إلهاء أو ضغط قهري.

## 6. إنتاج الأصول والرسوم
- [Epic: Rendering optimization](https://dev.epicgames.com/documentation/unreal-engine/guidelines-for-optimizing-rendering-for-realtime-in-unreal-engine)، [Mobile optimization](https://dev.epicgames.com/documentation/unreal-engine/optimization-and-development-best-practices-for-mobile-projects-in-unreal-engine?lang=en-US)، [Godot 4.8: Optimizing 3D](https://docs.godotengine.org/en/4.8/tutorials/performance/optimizing_3d_performance.html).
- التقنيات: خفض تقديمات GPU حسب المادة، استخدام instance colors، LOD لهوية الشكل، ظلال بميزانية، تجنب الشفافية الكبيرة والضوء المتعدد، فصل أداء منخفض عن جماليات قوية. لا قيمة ثابتة لمثلثات أو draw calls تكفي وحدها للإعلان عن جودة.
- التطبيق v20.2: مسار Performance للبيئة يجمع نفس الأشكال ومواضعها حسب نوع mesh/فئة الإضاءة؛ 30→8، 27→8، 24→11، 23→7، 26→11 دفعة ثابتة. تحقق آلي من 711+589+1185+511+786=3782 نسخة هندسية و305 مصادمات دون تغيير. حفظ quality/balanced الأصلية؛ فحص بصري وحقيقي مطلوب. shader أخف يحافظ على خمسة أنماط أرضية.

## 7. تحميل الأصول، الذاكرة، shaders
- [Epic: Async Level Loading](https://dev.epicgames.com/documentation/en-us/unreal-engine/asynchronous-level-loading-in-unreal-engine)، [Godot: Reducing pipeline stutter](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)، [Android: Optimize games](https://developer.android.com/games/optimize?authuser=63) و[Reduce game size](https://developer.android.com/games/optimize/game-size?authuser=429).
- المبدأ: عدم تحميل خط سير اللعبة تحت عنوان ثنائي الأبعاد؛ قياس ready وvisible وcontrollable منفصلة؛ عدم ادعاء shader bake في Compatibility. استعادة موارد المشاهد والذاكرة عند العودة للقائمة.
- v20.1: 343→24 عقدة في القائمة و102→19 resource؛ إثبات شاشة العنوان في الهاتف، لكن تحميل القطاع 29s تقريباً، 4–6FPS خلال اللعبة. v20.2: عرض loading قبل البناء وإضافة أحداث زمن CPU/أول render return، تبسيط shaders، 65% 3D resolution فقط (من [Godot resolution scaling](https://docs.godotengine.org/en/4.8/tutorials/3d/resolution_scaling.html)). لا تغيير لمقياس HUD. تحقق من الفريمات الأصلية قبل وصفه بتحسين مثبت.

## 8. الصوت كمعلومة لعب
- [Epic: Audio Mixer](https://dev.epicgames.com/documentation/unreal-engine/audio-mixer-overview-in-unreal-engine)، [Sound Concurrency](https://dev.epicgames.com/documentation/unreal-engine/sound-concurrency-reference-guide).
- فائدة: ميزانية أصوات، تفضيل التحذيرات والقدرات والمهمة على الأصوات العرضية، مستوى الصوت وتداخل مؤثرات القتال، أصوات اتجاهية وترجمة التحذيرات بصرياً. التطبيق: مؤثرات أصلية غير موسيقية، أصوات الأماكن المختلفة، radio/notice، حدود عمر المؤثرات، pause/resume. يحتاج اختبار سماع على هاتف، مع اختبار الكثافة والأولوية، لا تكفي سلامة ملف WAV.

## 9. واجهات المستخدم والوصول
- [Microsoft Xbox Accessibility: 101](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101)، [102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102).
- الفكرة: وضوح النص/التباين والتنقل، أزرار مستجيبة وقابلة للفهم، تكافؤ الوظائف بين طرق الإدخال. لا نسخ واجهة من لعبة أخرى.
- التطبيق: English/عربية، Clear action names، زر منظور واضح، safe-area، شاشات وإعدادات منفصلة. اختبارات UI fixture 11,490 تحققاً و72 عرضاً WebGL و66 تفاعلاً، منفصلة عن اللعب. ما يزال تداخل علامة LOCK عند قرب الكاميرا مشكلة فنية محتملة؛ يجب تقليل حجم العلامات أو تحويلها إلى HUD عند الاقتراب، مع عدم إخفاء الهدف.

## 10. الحفظ والثبات
- [Epic: Saving and Loading](https://dev.epicgames.com/documentation/en-us/unreal-engine/saving-and-loading-your-game-in-unreal-engine).
- فصل بيانات الحفظ عن المشهد ورسوم المؤثرات؛ حفظ ذري مع fallback، ترحيل نسخ البيانات واختبار فساد الملف. التطبيق: حزمة QA مستقلة، save schema/version، تفضيلات مستقلة، تحقق من reload. لا حذف للحفظ الأصلي.

## 11. بوابة الاختبارات والهندسة القابلة للتكرار
- [Epic: Automation Test Framework](https://dev.epicgames.com/documentation/unreal-engine/automation-test-framework-in-unreal-engine)، [Gauntlet](https://dev.epicgames.com/documentation/unreal-engine/gauntlet-automation-framework-overview-in-unreal-engine)، [Android GPU Inspector](https://developer.android.com/agi/frame-trace/frame-profiler?authuser=471)، [Arm Graphics Analyzer](https://developer.arm.com/tools-and-software/graphics-analyzer).
- اختبار كل وحدة، دمج، مسار آلي كامل، ثم لعب فعلي، screenshots، exact APK SHA، تقرير عدم التراجع، قياس p95/p99 وأبطأ إطار وdraw calls. Android 30fps مستهدف مبدئياً في الفئة المنخفضة (ليس نتيجة). 60fps طموح للأجهزة القوية. لا تستبدل رسم الشاشة بإشارة state.
- في مرحلة v20.1، نجاح 577/577 و25/25 WebGL لا يلغي فشل A13. لا نشر إلى main قبل بوابة حقيقية.

## 12. إدارة الإنتاج
- سجل المصادر والتراخيص، فرق واضح بين المختبر والنسخة الرسمية، versioning، توقيع APK، حفظ الأدلة وبيانات القياس. لا assets من ألعاب تجارية بلا إذن، لا موسيقى محمية. مقارنة بألعاب كبرى تُجرى على المبادئ المنشورة وليس استنساخ الهوية.
- معيار نهائي: جودة فنية، التحكم، UX، القصة والقتال، صوت، أداء على أجهزة حقيقية، واستقرار طويل. تحسين واحد لا يستبدل جميع الاختبارات، والقبول النهائي قرار فني مع المالك.
