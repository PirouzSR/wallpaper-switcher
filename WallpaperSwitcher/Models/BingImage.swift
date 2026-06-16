import Foundation

struct BingResponse: Decodable, Sendable {
    let images: [BingImage]
}

struct BingImage: Decodable, Sendable {
    let urlbase: String
    let title: String?
    let copyright: String?

    var uhdURL: URL {
        URL(string: "https://www.bing.com\(urlbase)_UHD.jpg")!
    }
}
