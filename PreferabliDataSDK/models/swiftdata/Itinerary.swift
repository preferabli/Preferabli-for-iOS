//
//  Itinerary.swift
//  PreferabliDataSDK
//
//  SwiftData models for itinerary payloads.
//

import Foundation
import SwiftData

/// Rows retained during refresh so other contexts can finish reading them safely.
protocol ItineraryTombstone: AnyObject {
    var isTombstoned: Bool { get set }
}

@Model
public final class Itinerary: HasIntID, HasTimestamps, HasImage {

    public var isTombstoned: Bool = false

    @Attribute(.unique) public var id: Int
    public var created_at: Date = Foundation.Date.now
    public var updated_at: Date = Foundation.Date.now

    /// Kept separate from created_at's historical local-insertion default.
    public var server_created_at: Date?

    public var name: String?
    public var type: String?

    /// Guide item heading style; nil uses the app's default size and alignment.
    public var section_title_justification: String?
    public var section_title_size: Double?

    /// Persisted using the same naming convention as ContentItem and Market.
    public var desc: String?
    public var curator_personality_description: String?
    
    public var color_hex_primary: String?
    public var text_color_hex: String?

    /// Denormalized foreign key when the itinerary belongs to a market.
    public var market_id: Int?
    
    public var badge_title: String?
    public var badge_icon: String?
    public var badge_color_hex_primary: String?
    public var badge_color_hex_secondary: String?
    public var badge_gradient_css: String?
    public var badge_text_color_hex: String?
    public var duration_minutes_low: Int?
    public var duration_minutes_high: Int?
    public var distance_display: Int?
    public var distance_display_low: Double?
    public var distance_display_high: Double?

    public var resolvedDistanceDisplay: Double? {
        distance_display_high ?? distance_display_low ?? distance_display.map(Double.init)
    }
    public var distance_unit: String?
    public var `public`: Bool = true

    @Relationship(deleteRule: .nullify)
    public var primary_image: Media?

    @Relationship(deleteRule: .nullify)
    public var images: [Media] = []

    @Relationship(deleteRule: .cascade, inverse: \ItineraryItem.itinerary)
    public var itinerary_items: [ItineraryItem] = []

    @Relationship(deleteRule: .cascade, inverse: \ItineraryMarketTrait.itinerary)
    public var market_trait_associations: [ItineraryMarketTrait] = []
    
    @Relationship(deleteRule: .cascade, inverse: \ItineraryHighlight.itinerary)
    public var highlights: [ItineraryHighlight] = []

    /// Resolved locally when the referenced market is available in SwiftData.
    @Relationship(deleteRule: .nullify)
    public var market: Market?
    
    @Relationship(deleteRule: .nullify)
    public var curator_personality: Personality?

    public init(id: Int, market: Market? = nil) {
        self.id = id
        self.market_id = market?.id
        self.market = market
    }

    public func getImage(width: Int, height: Int, quality: Int = 80) -> URL? {
        (primary_image ?? images.first)?.getImage(
            width: width,
            height: height,
            quality: quality
        )
    }

    public func getPlaceholderImage() -> String? {
        nil
    }

    public static func predicate(forID id: Int) -> Predicate<Itinerary> {
        #Predicate<Itinerary> { $0.id == id }
    }
}

@Model
public final class ItineraryItem: HasIntID, HasTimestamps, ItineraryTombstone {

    public var isTombstoned: Bool = false

    @Attribute(.unique) public var id: Int
    public var created_at: Date = Foundation.Date.now
    public var updated_at: Date = Foundation.Date.now

    public var time: String?
    public var name: String?
    public var desc: String?
    public var type: String?
    public var order: Int?
    public var optional: Bool = false
    public var hide_details: Bool = false

    public var itinerary_id: Int?

    @Relationship(deleteRule: .nullify)
    public var itinerary: Itinerary?

    @Relationship(deleteRule: .cascade, inverse: \ItineraryItemAssociation.itinerary_item)
    public var item_associations: [ItineraryItemAssociation] = []

    public init(id: Int, itinerary: Itinerary? = nil) {
        self.id = id
        self.itinerary = itinerary
        self.itinerary_id = itinerary?.id
    }

    public static func predicate(forID id: Int) -> Predicate<ItineraryItem> {
        #Predicate<ItineraryItem> { $0.id == id }
    }
}

/// Join row for Itinerary <-> MarketTrait.
///
/// A composite key is used because this relation can be returned without a stable
/// association id, matching the existing VenueMarketTrait approach.
@Model
public final class ItineraryMarketTrait {

    public var isTombstoned: Bool = false

    @Attribute(.unique) public var key: String

    /// Populated when the API does include an id for the join row.
    public var remote_id: Int?

    public var created_at: Date = Foundation.Date.now
    public var updated_at: Date = Foundation.Date.now
    public var order: Int?

    public var itinerary_id: Int
    public var market_trait_id: Int

    @Relationship(deleteRule: .nullify)
    public var itinerary: Itinerary

    @Relationship(deleteRule: .nullify, inverse: \MarketTrait.itinerary_market_traits)
    public var market_trait: MarketTrait

    public init(
        key: String,
        itinerary: Itinerary,
        market_trait: MarketTrait
    ) {
        self.key = key
        self.itinerary = itinerary
        self.itinerary_id = itinerary.id
        self.market_trait = market_trait
        self.market_trait_id = market_trait.id
    }

    public static func makeKey(itineraryID: Int, marketTraitID: Int) -> String {
        "itinerary:\(itineraryID)|trait:\(marketTraitID)"
    }

    public static func predicate(forKey key: String) -> Predicate<ItineraryMarketTrait> {
        #Predicate<ItineraryMarketTrait> { $0.key == key }
    }
}

@Model
public final class ItineraryItemAssociation: HasIntID, HasTimestamps, ItineraryTombstone {

    public var isTombstoned: Bool = false

    @Attribute(.unique) public var id: Int
    public var created_at: Date = Foundation.Date.now
    public var updated_at: Date = Foundation.Date.now

    public var itinerary_item_id: Int?
    public var venue_id: Int?
    public var experience_id: Int?
    public var media_id: Int?
    public var itinerary_id: Int?
    public var cta_page_id: Int?
    public var parent_association_id: Int?
    public var desc: String?
    public var local_tip_title: String?
    public var local_tip: String?
    public var button_title: String?
    public var button_deeplink_url: String?
    public var button_icon: String?
    public var order: Int?

    public var description: String? {
        get { desc }
        set { desc = newValue }
    }

    @Relationship(deleteRule: .nullify)
    public var itinerary_item: ItineraryItem?

    @Relationship(deleteRule: .nullify, inverse: \ItineraryItemAssociation.item_associations)
    public var parent_association: ItineraryItemAssociation?

    @Relationship(deleteRule: .cascade)
    public var item_associations: [ItineraryItemAssociation] = []

    @Relationship(deleteRule: .nullify)
    public var venue: Venue?
    
    @Relationship(deleteRule: .nullify)
    public var experience: Experience?

    @Relationship(deleteRule: .nullify)
    public var media: Media?

    @Relationship(deleteRule: .nullify)
    public var itinerary: Itinerary?

    @Relationship(deleteRule: .nullify)
    public var cta_page: CTAPage?

    @Relationship(deleteRule: .cascade, inverse: \ItineraryHighlight.itinerary_item_association)
    public var highlights: [ItineraryHighlight] = []

    public init(id: Int, itinerary_item: ItineraryItem? = nil) {
        self.id = id
        self.itinerary_item = itinerary_item
        self.itinerary_item_id = itinerary_item?.id
    }

    public static func predicate(forID id: Int) -> Predicate<ItineraryItemAssociation> {
        #Predicate<ItineraryItemAssociation> { $0.id == id }
    }
}

@Model
public final class ItineraryHighlight: HasIntID, HasTimestamps, ItineraryTombstone {

    public var isTombstoned: Bool = false

    @Attribute(.unique) public var id: Int
    public var created_at: Date = Foundation.Date.now
    public var updated_at: Date = Foundation.Date.now

    public var icon_url: String?
    public var order: Int?
    public var name: String?
    public var desc: String?
    public var type: String?

    @Relationship(deleteRule: .nullify)
    public var itinerary: Itinerary?

    @Relationship(deleteRule: .nullify)
    public var itinerary_item_association: ItineraryItemAssociation?

    public init(
        id: Int,
        itinerary: Itinerary? = nil,
        itinerary_item_association: ItineraryItemAssociation? = nil
    ) {
        self.id = id
        self.itinerary = itinerary
        self.itinerary_item_association = itinerary_item_association
    }

    public static func predicate(forID id: Int) -> Predicate<ItineraryHighlight> {
        #Predicate<ItineraryHighlight> { $0.id == id }
    }
}

public enum ItineraryHighlightType: String, CaseIterable, Sendable {
    case `default`
    case duration
    case distance
    case stopCount = "stop_count"
    case additional
    case horizontal
    case vertical
}

extension ItineraryHighlight {
    public var highlightType: ItineraryHighlightType {
        ItineraryHighlightType(rawValue: type ?? "") ?? .default
    }
}

// Use active relationships for presentation; keep the stored relationships intact
// so a refresh does not invalidate models retained by an open screen.
extension Itinerary {
    public var activeItems: [ItineraryItem] { itinerary_items.filter { !$0.isTombstoned } }
    public var activeHighlights: [ItineraryHighlight] { highlights.filter { !$0.isTombstoned } }
    public var activeMarketTraits: [ItineraryMarketTrait] { market_trait_associations.filter { !$0.isTombstoned } }
}

extension ItineraryItem {
    public var activeAssociations: [ItineraryItemAssociation] { item_associations.filter { !$0.isTombstoned } }
}

extension ItineraryItemAssociation {
    public var activeAssociations: [ItineraryItemAssociation] { item_associations.filter { !$0.isTombstoned } }
    public var activeHighlights: [ItineraryHighlight] { highlights.filter { !$0.isTombstoned } }
}
