import SwiftUI
import LocalAuthentication

struct AuthView: View {
    @State private var isAuthenticated = false
    @State private var errorMessage = ""
    @State private var useBiometrics = true

    var body: some View {
        if isAuthenticated {
            MainView()
        } else {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: useBiometrics ? "faceid" : "lock.fill")
                    .font(.system(size: 72))
                    .foregroundColor(.blue)

                Text("BookKP")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text(useBiometrics ? "请完成生物识别验证以继续" : "请使用设备密码验证")
                    .foregroundColor(.secondary)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Spacer()

                Button(action: authenticate) {
                    Label("验证身份", systemImage: useBiometrics ? "faceid" : "lock.fill")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            }
            .onAppear(perform: authenticate)
        }
    }

    private func authenticate() {
#if targetEnvironment(simulator)
        // 模拟器不支持真实生物识别，直接通过
        isAuthenticated = true
        return
#endif
        let context = LAContext()
        var error: NSError?

        let policy: LAPolicy
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            policy = .deviceOwnerAuthenticationWithBiometrics
            useBiometrics = true
        } else {
            policy = .deviceOwnerAuthentication
            useBiometrics = false
        }

        context.evaluatePolicy(
            policy,
            localizedReason: "验证您的身份以访问记账软件"
        ) { success, authError in
            DispatchQueue.main.async {
                if success {
                    isAuthenticated = true
                } else {
                    errorMessage = authError?.localizedDescription ?? "验证失败，请重试"
                }
            }
        }
    }
}
