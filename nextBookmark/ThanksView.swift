//
//  ThanksView.swift
//  nextBookmark
//
//  Created by Kai on 24.02.20.
//  Copyright © 2020 Kai. All rights reserved.
//
//  Pushed from SettingsView, which already provides the enclosing
//  NavigationView (BookmarksView's, at the root) — this view must not wrap
//  itself in another one, or the navigation bar ends up with two back
//  buttons instead of one.
//

import SwiftUI

struct ThanksView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image("AboutAppIcon")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(radius: 1)

                Text("nextBookmark")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("An open-source iOS client for Nextcloud Bookmarks.", comment: "About screen tagline under the app name")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Text("Version \(Self.version)")
                    .font(.footnote)
                    .foregroundColor(.secondary)

                VStack(spacing: 8) {
                    Text("Originally created by Kai (2020). Extended and published by Stephan Kitzler-Walli.", comment: "About screen credit for the app's original author and current maintainer")
                        .multilineTextAlignment(.center)
                    Button(action: {
                        openURL("https://gitlab.com/altepizza/nextbookmark")
                    }) {
                        Text("Original Project", comment: "Link label to the original maintainer's project")
                    }
                }

                VStack(spacing: 8) {
                    Text("nextBookmark is free software under the GNU General Public License v3.0. Its source code is available. It is distributed on the App Store with the permission of the original author.", comment: "About screen license and distribution note")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                    Button(action: {
                        openURL(Self.sitePage("source.html"))
                    }) {
                        Text("Source Code", comment: "Link label to the app's source code page")
                    }
                    Button(action: {
                        openURL(Self.sitePage("privacy.html"))
                    }) {
                        Text("Privacy Policy")
                    }
                    NavigationLink(destination: LicensesView()) {
                        Text("Licenses and Notices", comment: "Link label to the third-party license texts")
                    }
                }
                .padding(.top)

                Text("Unofficial client. Nextcloud is a trademark of Nextcloud GmbH.", comment: "About screen trademark notice")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Spacer()

                VStack {
                    Text("Also thanks to...")
                    Button(action: {
                        openURL("https://github.com/Alamofire/Alamofire")
                    }) {
                        Text("Alamofire")
                    }

                    Button(action: {
                        openURL("https://nextcloud.com/")
                    }) {
                        Text("Nextcloud")
                    }

                    Button(action: {
                        openURL("https://github.com/nextcloud/bookmarks")
                    }) {
                        Text("Nextcloud Bookmarks")
                    }

                    Button(action: {
                        openURL("https://github.com/SwiftyJSON/SwiftyJSON")
                    }) {
                        Text("SwiftyJSON")
                    }
                }.padding()
            }
            .padding()
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    /// The app's page on app4that.at in German or English, matching the device language.
    static func sitePage(_ page: String) -> String {
        let lang = Locale.preferredLanguages.first?.hasPrefix("de") == true ? "de" : "en"
        return "https://app4that.at/\(lang)/apps/nextbookmark/\(page)"
    }

    private func openURL(_ string: String) {
        guard let url = URL(string: string) else { return }
        UIApplication.shared.open(url)
    }
}



/// The bundled third-party license texts (ThirdPartyNotices.txt).
struct LicensesView: View {
    /// Third-party notices followed by the app's own license (GPL-3.0).
    private var text: String {
        func bundled(_ name: String, _ ext: String?) -> String {
            guard let url = Bundle.main.url(forResource: name, withExtension: ext),
                  let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
            return text
        }
        return bundled("ThirdPartyNotices", "txt")
            + "\n\n## nextBookmark – GNU General Public License v3.0\n\n"
            + bundled("LICENSE", nil)
    }

    var body: some View {
        ScrollView {
            Text(text)
                .font(.system(.footnote, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .textSelection(.enabled)
        }
        .navigationTitle(Text("Licenses and Notices", comment: "Title of the third-party license screen"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ThanksView_Previews: PreviewProvider {
    static var previews: some View {
        ThanksView()
    }
}
