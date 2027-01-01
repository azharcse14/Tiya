/// `idle -> listening -> thinking -> speaking -> idle`, plus [error].
/// The mic is on only in [listening].
enum VoiceSessionState { idle, listening, thinking, speaking, error }
