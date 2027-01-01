BEGIN;

-- تأكيد الأب الرئيسي للحسابات الفرعية في الأصول المتداولة.
UPDATE public.acc_chart_of_accounts
SET category = 'asset',
    normal_side = 'debit',
    parent_id = 'coa_1100'
WHERE code LIKE '110%'
  AND code <> '1100';

-- تغذية الدليل القياسي من قاعدة البيانات إذا كان الجدول فارغاً أو ناقصاً.
INSERT INTO public.acc_chart_of_accounts
    (id, code, name, category, normal_side, parent_id, opening_balance)
VALUES
    ('coa_1000', '1000', 'الأصول', 'asset', 'debit', '', 0),
    ('coa_1100', '1100', 'الأصول المتداولة', 'asset', 'debit', 'coa_1000', 0),
    ('coa_1101', '1101', 'الصندوق الرئيسي', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1102', '1102', 'البنوك والحسابات الجارية', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1103', '1103', 'حسابات العملاء والمدينين', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1104', '1104', 'حسابات الصرافين (لنا)', 'asset', 'debit', 'coa_1100', 0),
    ('coa_1105', '1105', 'عهد الموظفين والمخلصين', 'asset', 'debit', 'coa_1100', 0),
    ('coa_2000', '2000', 'الخصوم والالتزامات', 'liability', 'credit', '', 0),
    ('coa_2100', '2100', 'الالتزامات المتداولة', 'liability', 'credit', 'coa_2000', 0),
    ('coa_2101', '2101', 'الموردون والجهات الدائنة', 'liability', 'credit', 'coa_2100', 0),
    ('coa_2102', '2102', 'حسابات الصرافين (عليهم)', 'liability', 'credit', 'coa_2100', 0),
    ('coa_2103', '2103', 'رسوم وأمانات جمركية مستحقة', 'liability', 'credit', 'coa_2100', 0),
    ('coa_3000', '3000', 'حقوق الملكية', 'equity', 'credit', '', 0),
    ('coa_3101', '3101', 'رأس المال', 'equity', 'credit', 'coa_3000', 0),
    ('coa_3102', '3102', 'الأرباح المحتجزة / فائض التشغيل', 'equity', 'credit', 'coa_3000', 0),
    ('coa_4000', '4000', 'الإيرادات التشغيلية', 'revenue', 'credit', '', 0),
    ('coa_4101', '4101', 'إيرادات أجور التخليص الجمركي', 'revenue', 'credit', 'coa_4000', 0),
    ('coa_4102', '4102', 'إيرادات خدمات ومتابعة البيانات', 'revenue', 'credit', 'coa_4000', 0),
    ('coa_4103', '4103', 'إيرادات أخرى متنوعة', 'revenue', 'credit', 'coa_4000', 0),
    ('coa_5000', '5000', 'المصروفات التشغيلية والإدارية', 'expense', 'debit', '', 0),
    ('coa_5101', '5101', 'رسوم بيانات وأرضيات جمركية مدفوعة', 'expense', 'debit', 'coa_5000', 0),
    ('coa_5102', '5102', 'مصروفات تشغيل القواطر والمنافذ', 'expense', 'debit', 'coa_5000', 0),
    ('coa_5103', '5103', 'الرواتب والأجور والحوافز', 'expense', 'debit', 'coa_5000', 0),
    ('coa_5104', '5104', 'إيجارات ومرافق ومصاريف إدارية', 'expense', 'debit', 'coa_5000', 0)
ON CONFLICT (id) DO UPDATE SET
    code = EXCLUDED.code,
    name = EXCLUDED.name,
    category = EXCLUDED.category,
    normal_side = EXCLUDED.normal_side,
    parent_id = EXCLUDED.parent_id;

UPDATE public.acc_journal_entries
SET voucher_type = 'journal'
WHERE voucher_type IN ('jv', 'JV', '', 'يومية');

COMMIT;
