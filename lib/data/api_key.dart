/// 个人构建内置的音源服务密钥（仅本仓库的个人使用构建）。
///
/// 公开构建请清空此值，改用 `--dart-define=LXD_API_KEY=...` 注入。
const String kBuiltinSourceKey = String.fromEnvironment(
  'LXD_API_KEY',
  defaultValue: 'CERU_KEY-57BD9129-FE66-4C99-BC02-1EC46B160EDE',
);
