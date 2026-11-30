import Foundation

/// Supabase settings from Info.plist (fed by Config/Secrets.xcconfig, generated from .env). Never hardcoded.
/// Without both values the app stays local-first and fully usable.
enum SyncConfig {
    static var supabaseURL: URL? { AppConfiguration.string("SUPABASE_URL").flatMap(URL.init(string:)) }
    static var anonKey: String? { AppConfiguration.string("SUPABASE_ANON_KEY") }
    static var isConfigured: Bool { supabaseURL != nil && anonKey != nil }
}
