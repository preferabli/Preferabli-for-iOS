import SwiftData
import Foundation

@Model
public final class CTABucket: Identifiable, HasIntID {

    @Attribute(.unique) public var id: Int

    public var created_at: Date = Foundation.Date.now
    public var updated_at: Date = Foundation.Date.now

    public var type: String?
    public var dynamic_market_id: Int?
    public var name: String?
    public var desc: String?
    public var item_height: Int?
    public var item_width: Int?
    public var item_corner_radius: Int?
    public var deeplink_url: String?

    @Relationship(deleteRule: .cascade, inverse: \CTABucketItemAssociation.bucket)
    public var bucket_item_associations: [CTABucketItemAssociation] = []

    @Relationship(deleteRule: .cascade)
    public var bucket_associations: [CTABucketAssociation]?

    public init(id: Int) {
        self.id = id
    }

    public static func predicate(forID id: Int) -> Predicate<CTABucket> {
        #Predicate<CTABucket> { $0.id == id }
    }
}
