class_name DateTimeName
static func now() -> String: return Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
