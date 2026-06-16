import Foundation

actor BingService {
    private let apiURL = URL(string: "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=en-US")!
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    func fetchLatestImage() async throws -> BingImage {
        let (data, _) = try await session.data(from: apiURL)
        let response = try JSONDecoder().decode(BingResponse.self, from: data)
        guard let image = response.images.first else {
            throw URLError(.badServerResponse)
        }
        return image
    }

    func downloadImageData(for image: BingImage) async throws -> Data {
        let (data, _) = try await session.data(from: image.uhdURL())
        return data
    }
}
