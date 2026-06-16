import Foundation

struct BingResponse: Decodable, Sendable {
    let images: [BingImage]
}

struct BingImage: Decodable, Sendable {
    let urlbase: String
    let title: String?
    let copyright: String?

    func uhdURL() throws -> URL {
        guard let url = URL(string: "https://www.bing.com\(urlbase)_UHD.jpg") else {
            throw URLError(.badURL)
        }
        return url
    }
}
