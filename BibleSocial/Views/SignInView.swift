import SwiftUI
import AuthenticationServices

/// The sign-in gate. Sign in with Apple gives a stable, per-app user id — no password, minimal data.
struct SignInView: View {
    var session: Session
    @State private var error: String?

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            VStack(spacing: 14) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Brand.gold)
                Text("Bible Social")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Brand.cream)
                Text("Read, react, and discuss Scripture together.")
                    .font(.subheadline)
                    .foregroundStyle(Brand.creamDim)
                    .multilineTextAlignment(.center)
            }
            Spacer()

            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = []   // we only need the stable user id
            } onCompletion: { result in
                handle(result)
            }
            .signInWithAppleButtonStyle(.white)
            .frame(height: 52)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            if let error {
                Text(error).font(.caption).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            Text("We never post without you. No password, no email required.")
                .font(.caption2)
                .foregroundStyle(Brand.creamDim)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.navy.ignoresSafeArea())
    }

    private func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else {
                error = "Unexpected credential."
                return
            }
            let id = credential.user
            Task { await session.signedIn(appleUserID: id) }
        case .failure(let err):
            // User-cancelled is not an error worth showing.
            if (err as? ASAuthorizationError)?.code != .canceled {
                error = err.localizedDescription
            }
        }
    }
}
