import SwiftUI
import LocalAuthentication

struct AuthView: View {
    @State private var isAuthenticated = false
    @State private var errorMessage = ""

    var body: some View {
        if isAuthenticated {
            MainView()
        } else {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "faceid")
                    .font(.system(size: 72))
                    .foregroundColor(.blue)

                Text("BookKP")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("请完成生物识别验证以继续")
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
                    Label("验证身份", systemImage: "faceid")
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
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            errorMessage = error?.localizedDescription ?? "设备不支持生物识别"
            return
        }

        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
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
