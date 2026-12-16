/// The pages of the first-launch guide, in order.
enum OnboardingStep: Int, CaseIterable {
    case welcome
    case microphone
    case accessibility
    case keys
    case cleanup
    case history
    case tryIt

    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { OnboardingStep(rawValue: rawValue - 1) }
}
