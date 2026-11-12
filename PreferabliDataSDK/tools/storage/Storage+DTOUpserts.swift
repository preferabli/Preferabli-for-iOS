//
//  Storage+DTOUpserts.swift
//  Preferabli
//
//  Created by Nicholas Bortolussi on 10/14/25.
//

import Foundation
import SwiftData

// MARK: - Cancellation helpers
extension Storage {
    /// Upserts are always invoked inside `withBackgroundContext`, `withBackgroundContextAsync`, or `withContext`.
    /// Still, we must cooperate with Task cancellation because logout may be deleting the graph concurrently.
    @inline(__always)
    nonisolated static func checkCancelled() throws {
        try Task.checkCancellation()
    }

    /// Use right before *relationship setters* / collection replacements, which are the hottest crash points
    /// when instances have been invalidated by a wipe.
    @inline(__always)
    nonisolated static func checkCancelledBeforeRelationshipWrite() throws {
        try Task.checkCancellation()
    }
}

extension Storage {

    // MARK: Product

    @discardableResult
    nonisolated static func upsertProduct(from dto: ProductDTO, tempProductId: Int? = nil, in ctx: ModelContext) throws -> Product {

        try checkCancelled()

        let product: Product
        if let pid = tempProductId, let temp = try Storage.fetchById(Product.self, id: pid, in: ctx) {
            product = temp
            if product.id != dto.id { product.id = dto.id }
        } else {
            product = try fetchOrInsert(Product.self, id: dto.id, in: ctx) { Product(id: dto.id) }
        }

        try checkCancelled()

        if product.name != dto.name { product.name = dto.name }
        product.created_at = dto.created_at ?? product.created_at
        product.updated_at = dto.updated_at ?? product.updated_at
        if product.brand != dto.brand { product.brand = dto.brand }
        if product.decant != dto.decant { product.decant = dto.decant }
        if product.grape != dto.grape { product.grape = dto.grape }
        if product.brand_lat != dto.brand_lat { product.brand_lat = dto.brand_lat }
        if product.brand_lon != dto.brand_lon { product.brand_lon = dto.brand_lon }
        if product.show_year_dropdown != dto.show_year_dropdown { product.show_year_dropdown = dto.show_year_dropdown }
        if product.recommendable != dto.recommendable { product.recommendable = dto.recommendable }
        if product.region != dto.region { product.region = dto.region }
        if product.type != dto.type { product.type = dto.type }
        if product.category != dto.category { product.category = dto.category }
        if product.subcategory != dto.subcategory { product.subcategory = dto.subcategory }
        if product.brand_id != dto.brand_id { product.brand_id = dto.brand_id }
        if product.product_hash != dto.hash { product.product_hash = dto.hash }
        if product.country_code != dto.country_code { product.country_code = dto.country_code }
        // Primary image
        if let imgDTO = dto.primary_image {
            try checkCancelled()
            let media = try upsertMedia(from: imgDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if product.primary_image !== media {
                product.primary_image = media
            }
        }

        // Variants
        var mostRecentYear = -2
        product.cachedMostRecentVariant = nil

        if let vDTOs = dto.variants {
            for vDTO in vDTOs {
                try checkCancelled()
                let variant = try upsertVariant(from: vDTO, product: product, in: ctx)
                if variant.year > mostRecentYear {
                    mostRecentYear = variant.year

                    try checkCancelledBeforeRelationshipWrite()
                    product.cachedMostRecentVariant = variant
                }
            }
        }

        if let latest = dto.latest_variant_num_dollar_signs, latest != 0 {
            if try fetchAnyVariant(productId: product.id, in: ctx) == nil {
                try checkCancelled()

                let variant = Variant(
                    id: generateRandomLongId(),
                    year: Variant.CURRENT_VARIANT_YEAR,
                    product: product
                )
                variant.num_dollar_signs = latest
                variant.isTombstoned = false

                ctx.insert(variant)

                try checkCancelledBeforeRelationshipWrite()
                product.cachedMostRecentVariant = variant
            }
        }

        return product
    }
    
    nonisolated static func fetchVariant(
        productId: Int,
        year: Int,
        in ctx: ModelContext
    ) throws -> Variant? {
        var fd = FetchDescriptor<Variant>(
            predicate: #Predicate<Variant> {
                $0.product.id == productId &&
                $0.year == year &&
                $0.isTombstoned == false
            },
            sortBy: [
                SortDescriptor(\Variant.id, order: .reverse)
            ]
        )
        fd.fetchLimit = 1
        return try ctx.fetch(fd).first
    }

    nonisolated static func fetchAnyVariant(
        productId: Int,
        in ctx: ModelContext
    ) throws -> Variant? {
        var fd = FetchDescriptor<Variant>(
            predicate: #Predicate<Variant> {
                $0.product.id == productId &&
                $0.isTombstoned == false
            }
        )
        fd.fetchLimit = 1
        return try ctx.fetch(fd).first
    }

    // MARK: ProductProfile

    @discardableResult
    nonisolated static func upsertProductProfile(
        from dto: ProductProfileDTO,
        for product: Product,
        in ctx: ModelContext
    ) throws -> ProductProfile {

        try checkCancelled()

        let profile = try fetchOrInsert(ProductProfile.self, id: product.id, in: ctx) { ProductProfile(product: product) }

        try checkCancelledBeforeRelationshipWrite()
        profile.product = product
        if product.profile !== profile {
            product.profile = profile
        }

        try checkCancelled()

        profile.refreshed_at = Date()
        if profile.trait1Name != dto.trait1Name { profile.trait1Name = dto.trait1Name }
        if profile.trait2Name != dto.trait2Name { profile.trait2Name = dto.trait2Name }
        if profile.trait3Name != dto.trait3Name { profile.trait3Name = dto.trait3Name }
        if profile.trait4Name != dto.trait4Name { profile.trait4Name = dto.trait4Name }
        if profile.trait1Level != dto.trait1Level { profile.trait1Level = dto.trait1Level }
        if profile.trait2Level != dto.trait2Level { profile.trait2Level = dto.trait2Level }
        if profile.trait3Level != dto.trait3Level { profile.trait3Level = dto.trait3Level }
        if profile.trait4Level != dto.trait4Level { profile.trait4Level = dto.trait4Level }
        if profile.flavor1Name != dto.flavor1Name { profile.flavor1Name = dto.flavor1Name }
        if profile.flavor2Name != dto.flavor2Name { profile.flavor2Name = dto.flavor2Name }
        if profile.flavor3Name != dto.flavor3Name { profile.flavor3Name = dto.flavor3Name }
        if profile.flavor4Name != dto.flavor4Name { profile.flavor4Name = dto.flavor4Name }
        if profile.flavor1Image != dto.flavor1Image { profile.flavor1Image = dto.flavor1Image }
        if profile.flavor2Image != dto.flavor2Image { profile.flavor2Image = dto.flavor2Image }
        if profile.flavor3Image != dto.flavor3Image { profile.flavor3Image = dto.flavor3Image }
        if profile.flavor4Image != dto.flavor4Image { profile.flavor4Image = dto.flavor4Image }
        if profile.food_category_1_name != dto.food_category_1_name { profile.food_category_1_name = dto.food_category_1_name }
        if profile.food_category_2_name != dto.food_category_2_name { profile.food_category_2_name = dto.food_category_2_name }
        if profile.food_category_3_name != dto.food_category_3_name { profile.food_category_3_name = dto.food_category_3_name }
        if profile.food_category_4_name != dto.food_category_4_name { profile.food_category_4_name = dto.food_category_4_name }
        if profile.food_category_1_icon_png_url != dto.food_category_1_icon_png_url { profile.food_category_1_icon_png_url = dto.food_category_1_icon_png_url }
        if profile.food_category_2_icon_png_url != dto.food_category_2_icon_png_url { profile.food_category_2_icon_png_url = dto.food_category_2_icon_png_url }
        if profile.food_category_3_icon_png_url != dto.food_category_3_icon_png_url { profile.food_category_3_icon_png_url = dto.food_category_3_icon_png_url }
        if profile.food_category_4_icon_png_url != dto.food_category_4_icon_png_url { profile.food_category_4_icon_png_url = dto.food_category_4_icon_png_url }
        return profile
    }

    @discardableResult
    nonisolated static func upsertPreferenceData(
        from dto: PreferenceDataDTO,
        for product: Product,
        in ctx: ModelContext
    ) throws -> PreferenceData {

        try checkCancelled()

        var preference_data = product.preference_data
        if preference_data == nil {
            let created = PreferenceData(product: product)

            try checkCancelledBeforeRelationshipWrite()
            product.preference_data = created

            ctx.insert(created)
            preference_data = created
        }

        let data = preference_data!

        try checkCancelled()

        data.refreshed_at = Date()
        if data.title != dto.title { data.title = dto.title }
        if data.confidence_code != dto.confidence_code { data.confidence_code = dto.confidence_code }
        if data.details != dto.details { data.details = dto.details }
        if data.formatted_predict_rating != dto.formatted_predict_rating { data.formatted_predict_rating = dto.formatted_predict_rating }
        return data
    }

    // MARK: Variant

    @discardableResult
    nonisolated static func upsertVariant(
        from dto: VariantDTO,
        product: Product,
        in ctx: ModelContext
    ) throws -> Variant {

        try checkCancelled()

        let v: Variant

        if let existing = try fetchById(Variant.self, id: dto.id, in: ctx) {
            v = existing
        } else if dto.id > 0,
                  let temp = try fetchTempVariant(
                      productId: product.id,
                      year: dto.year,
                      in: ctx
                  ) {
            v = temp
            if v.id != dto.id { v.id = dto.id }
        } else {
            v = Variant(id: dto.id, year: dto.year, product: product)
            ctx.insert(v)
        }

        if v.year != dto.year { v.year = dto.year }
        try checkCancelledBeforeRelationshipWrite()
        v.product = product

        v.created_at = dto.created_at ?? v.created_at
        v.updated_at = dto.updated_at ?? v.updated_at
        if v.num_dollar_signs != dto.num_dollar_signs { v.num_dollar_signs = dto.num_dollar_signs }
        if v.price != dto.price { v.price = dto.price }
        if v.recommendable != dto.recommendable { v.recommendable = dto.recommendable }
        v.isTombstoned = false

        if let imgDTO = dto.primary_image {
            let media = try upsertMedia(from: imgDTO, in: ctx)
            if v.primary_image !== media {
                v.primary_image = media
            }
        }

        return v
    }
    
    private nonisolated static func fetchTempVariant(
        productId: Int,
        year: Int,
        in ctx: ModelContext
    ) throws -> Variant? {
        var fd = FetchDescriptor<Variant>(
            predicate: #Predicate<Variant> {
                $0.product.id == productId &&
                $0.year == year &&
                $0.id < 0 &&
                $0.isTombstoned == false
            }
        )
        fd.fetchLimit = 1
        return try ctx.fetch(fd).first
    }

    // MARK: Tag

    @discardableResult
    nonisolated static func upsertTag(from dto: TagDTO, variant: Variant, tempTagId: Int? = nil, in ctx: ModelContext) throws -> Tag {

        try checkCancelled()

        let t: Tag
        if let tid = tempTagId, let temp = try Storage.fetchById(Tag.self, id: tid, in: ctx) {
            t = temp
            if t.id != dto.id { t.id = dto.id }
        } else {
            t = try fetchOrInsert(Tag.self, id: dto.id, in: ctx) { Tag(id: dto.id, collection_id: dto.collection_id, variant: variant) }
        }

        try checkCancelled()

        if t.collection_id != dto.collection_id { t.collection_id = dto.collection_id }
        if t.comment != dto.comment { t.comment = dto.comment }
        t.created_at = dto.created_at ?? t.created_at
        if t.location != dto.location { t.location = dto.location }
        if t.badge != dto.badge { t.badge = dto.badge }
        if t.tagged_in_collection_id != dto.tagged_in_collection_id { t.tagged_in_collection_id = dto.tagged_in_collection_id }
        if t.tagged_in_channel_id != dto.tagged_in_channel_id { t.tagged_in_channel_id = dto.tagged_in_channel_id }
        if t.tagged_in_channel_name != dto.tagged_in_channel_name { t.tagged_in_channel_name = dto.tagged_in_channel_name }
        if t.type != dto.type { t.type = dto.type }
        t.updated_at = dto.updated_at ?? t.updated_at
        if t.user_id != dto.user_id { t.user_id = dto.user_id }
        if t.value != dto.value { t.value = dto.value }
        if t.occasion != dto.occasion { t.occasion = dto.occasion }
        if t.bin != dto.bin { t.bin = dto.bin }
        if t.variant_id != dto.variant_id { t.variant_id = dto.variant_id }
        if t.quantity != dto.quantity { t.quantity = dto.quantity }
        if t.format_ml != dto.format_ml { t.format_ml = dto.format_ml }
        if t.price != dto.price { t.price = dto.price }
        if t.customer_id != dto.customer_id { t.customer_id = dto.customer_id }
        let product = variant.product
        let newDate = t.created_at

        // These are just pointer assignments but still relationship-ish cached refs.
        try checkCancelledBeforeRelationshipWrite()

        if t.isRating() {
            let currentDate = product.cachedMostRecentRating?.created_at ?? .distantPast
            if newDate >= currentDate {
                product.cachedMostRecentRating = t
            }
        } else if t.isWishlist() {
            let currentDate = product.cachedWishlist?.created_at ?? .distantPast
            if newDate >= currentDate {
                product.cachedWishlist = t
            }
        } else if t.tag_type == .COLLECTION, Storage.isCellarCollectionID(t.collection_id) {
            let currentDate = product.cachedCellar?.created_at ?? .distantPast
            if newDate >= currentDate {
                product.cachedCellar = t
            }
        }

        return t
    }

    // MARK: Media

    @discardableResult
    nonisolated static func upsertMedia(from dto: MediaDTO, in ctx: ModelContext) throws -> Media {
        try checkCancelled()

        let m = try fetchOrInsert(Media.self, id: dto.id, in: ctx) {
            Media(id: dto.id)
        }

        if m.id != dto.id { m.id = dto.id }
        if m.path != dto.path { m.path = dto.path }
        if m.type != dto.type { m.type = dto.type }
        if m.mime_type != dto.mime_type { m.mime_type = dto.mime_type }
        if let posterDTO = dto.poster {
            try checkCancelled()

            // Do not allow a Media row to point to itself as its poster.
            guard posterDTO.id != dto.id else {
                try checkCancelledBeforeRelationshipWrite()
                m.poster = nil
                return m
            }

            let poster = try upsertInternalMedia(from: posterDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()

            // Do NOT use `m.poster !== poster` here.
            // Accessing `m.poster` can fault stale/future backing data.
            m.poster = poster
        } else {
            try checkCancelledBeforeRelationshipWrite()
            m.poster = nil
        }

        return m
    }
    
    @discardableResult
    nonisolated static func upsertInternalMedia(from dto: InternalMediaDTO, in ctx: ModelContext) throws -> Media {

        try checkCancelled()

        let m = try fetchOrInsert(Media.self, id: dto.id, in: ctx) { Media(id: dto.id) }
        if m.id != dto.id { m.id = dto.id }
        if m.path != dto.path { m.path = dto.path }
        if m.type != dto.type { m.type = dto.type }
        if m.mime_type != dto.mime_type { m.mime_type = dto.mime_type }
        return m
    }
    
    @discardableResult
    nonisolated static func upsertAffiliate(
        from dto: AffiliateDTO,
        in ctx: ModelContext
    ) throws -> Affiliate? {

        try checkCancelled()

        let affiliate = try fetchOrInsert(Affiliate.self, id: dto.id, in: ctx) {
            Affiliate(id: dto.id)
        }

        if affiliate.affiliate_code != dto.affiliate_code { affiliate.affiliate_code = dto.affiliate_code }
        if affiliate.affiliate_param != dto.affiliate_param { affiliate.affiliate_param = dto.affiliate_param }
        if affiliate.affiliate_description != dto.description { affiliate.affiliate_description = dto.description }
        if affiliate.filter_visible != dto.filter_visible { affiliate.filter_visible = dto.filter_visible }
        if affiliate.header_image_url != dto.header_image_url { affiliate.header_image_url = dto.header_image_url }
        if affiliate.logo_image_url != dto.logo_image_url { affiliate.logo_image_url = dto.logo_image_url }
        if affiliate.market_id != dto.market_id { affiliate.market_id = dto.market_id }
        if affiliate.name != dto.name { affiliate.name = dto.name }
        if affiliate.order != dto.order { affiliate.order = dto.order }
        if affiliate.slug != dto.slug { affiliate.slug = dto.slug }
        if affiliate.title != dto.title { affiliate.title = dto.title }
        if affiliate.visible != dto.visible { affiliate.visible = dto.visible }
        if let experienceDTOs = dto.experiences {
            var newExperiences: [Experience] = []
            newExperiences.reserveCapacity(experienceDTOs.count)

            for experienceDTO in experienceDTOs {
                try checkCancelled()

                guard
                    let venueID = experienceDTO.preferabli_venue_id,
                    let venue = try Storage.fetchById(Venue.self, id: venueID, in: ctx)
                else {
                    continue
                }

                let experience = try upsertExperience(
                    from: experienceDTO,
                    venue: venue,
                    in: ctx
                )
                experience.isUnlocked = true

                newExperiences.append(experience)
            }

            try checkCancelledBeforeRelationshipWrite()
            affiliate.experiences = newExperiences
        }

        return affiliate
    }

    @discardableResult
    nonisolated static func upsertExperience(
        from dto: ExperienceDTO,
        venue: Venue,
        in ctx: ModelContext
    ) throws -> Experience {

        try checkCancelled()

        let experience = try fetchOrInsert(Experience.self, id: dto.id, in: ctx) {
            Experience(id: dto.id, name: dto.name, venue: venue)
        }

        try checkCancelled()

        if experience.id != dto.id { experience.id = dto.id }
        if experience.status != dto.status { experience.status = dto.status }
        if experience.name != dto.name { experience.name = dto.name }
        if experience.booking_link != dto.booking_link { experience.booking_link = dto.booking_link }
        if experience.booking_terms != dto.booking_terms { experience.booking_terms = dto.booking_terms }
        if experience.affiliate_unlock_code != dto.affiliate_unlock_code { experience.affiliate_unlock_code = dto.affiliate_unlock_code }
        if experience.brand_id != dto.brand_id { experience.brand_id = dto.brand_id }
        if experience.cuvee_experience != dto.cuvee_experience { experience.cuvee_experience = dto.cuvee_experience }
        if experience.experience_description != dto.description { experience.experience_description = dto.description }
        if experience.experience_description_secondary != dto.description_secondary { experience.experience_description_secondary = dto.description_secondary }
        if experience.reservation_required != dto.reservation_required { experience.reservation_required = dto.reservation_required }
        if experience.discount_code != dto.discount_code { experience.discount_code = dto.discount_code }
        if experience.duration != dto.duration { experience.duration = dto.duration }
        if experience.experience_type != dto.experience_type { experience.experience_type = dto.experience_type }
        if experience.header_image_url != dto.header_image_url { experience.header_image_url = dto.header_image_url }
        if experience.is_ticketed != dto.is_ticketed { experience.is_ticketed = dto.is_ticketed }
        if experience.min_availability_notice_days != dto.min_availability_notice_days { experience.min_availability_notice_days = dto.min_availability_notice_days }
        if experience.no_published_hours != dto.no_published_hours { experience.no_published_hours = dto.no_published_hours }
        if experience.number_of_wines_poured != dto.number_of_wines_poured { experience.number_of_wines_poured = dto.number_of_wines_poured }
        if experience.order != dto.order { experience.order = dto.order }
        if experience.prepayment_required != dto.prepayment_required { experience.prepayment_required = dto.prepayment_required }
        if experience.price != dto.price { experience.price = dto.price }
        if experience.qualifier != dto.qualifier { experience.qualifier = dto.qualifier }
        if experience.qualifier_text != dto.qualifier_text { experience.qualifier_text = dto.qualifier_text }
        if experience.qualifier_title != dto.qualifier_title { experience.qualifier_title = dto.qualifier_title }
        if experience.reservation_api != dto.reservation_api { experience.reservation_api = dto.reservation_api }
        if experience.reservation_notice != dto.reservation_notice { experience.reservation_notice = dto.reservation_notice }
        if experience.reservation_options != dto.reservation_options { experience.reservation_options = dto.reservation_options }
        if experience.reservation_type != dto.reservation_type { experience.reservation_type = dto.reservation_type }
        if experience.show_upgrade != dto.show_upgrade { experience.show_upgrade = dto.show_upgrade }
        if experience.stripe_product_id != dto.stripe_product_id { experience.stripe_product_id = dto.stripe_product_id }
        if experience.terms_and_conditions != dto.terms_and_conditions { experience.terms_and_conditions = dto.terms_and_conditions }
        if experience.unit_label != dto.unit_label { experience.unit_label = dto.unit_label }
        if experience.upgrade_experience_id != dto.upgrade_experience_id { experience.upgrade_experience_id = dto.upgrade_experience_id }
        if experience.visible != dto.visible { experience.visible = dto.visible }
        if experience.wt_nft_id != dto.wt_nft_id { experience.wt_nft_id = dto.wt_nft_id }
        if experience.reservations_provider != dto.reservations_provider { experience.reservations_provider = dto.reservations_provider }
        if experience.cancellation_fee != dto.cancellation_fee { experience.cancellation_fee = dto.cancellation_fee }
        if experience.badge_title != dto.badge_title { experience.badge_title = dto.badge_title }
        if experience.badge_subtitle != dto.badge_subtitle { experience.badge_subtitle = dto.badge_subtitle }
        if experience.badge_color_hex != dto.badge_color_hex { experience.badge_color_hex = dto.badge_color_hex }
        if experience.badge_text_color_hex != dto.badge_text_color_hex { experience.badge_text_color_hex = dto.badge_text_color_hex }
        if experience.badge_gradient_css != dto.badge_gradient_css { experience.badge_gradient_css = dto.badge_gradient_css }
        if experience.collection_id != dto.collection_id { experience.collection_id = dto.collection_id }
        if experience.preferabli_image_url != dto.preferabli_image_url { experience.preferabli_image_url = dto.preferabli_image_url }
        if experience.is_booking_link_external != dto.is_booking_link_external { experience.is_booking_link_external = dto.is_booking_link_external }
        if experience.direct_to_booking != dto.direct_to_booking { experience.direct_to_booking = dto.direct_to_booking }
        // inside Storage.upsertExperience(...)
        if experience.isTombstoned {
            experience.isTombstoned = false
        }

        try checkCancelledBeforeRelationshipWrite()
        if experience.venue.id != venue.id {
            experience.venue = venue
        }

        // MARK: Operation Hours Normals
        if let hourDTOs = dto.operation_hours_normal {
            var newHours: [ExperienceOperationHoursNormal] = []
            newHours.reserveCapacity(hourDTOs.count)

            for hourDTO in hourDTOs {
                try checkCancelled()
                let hour = try upsertExperienceOperationHoursNormal(from: hourDTO, experience: experience, in: ctx)
                newHours.append(hour)
            }

            try checkCancelledBeforeRelationshipWrite()
            experience.operation_hours_normals = newHours
        }

        // MARK: Prices
        if let priceDTOs = dto.experience_prices {
            var newPrices: [ExperiencePrice] = []
            newPrices.reserveCapacity(priceDTOs.count)

            for priceDTO in priceDTOs {
                try checkCancelled()
                let price = try upsertExperiencePrice(from: priceDTO, experience: experience, in: ctx)
                newPrices.append(price)
            }

            try checkCancelledBeforeRelationshipWrite()
            experience.prices = newPrices
        }

        // MARK: Types
        if let typeDTOs = dto.experience_types {
            var newTypes: [ExperienceType] = []
            newTypes.reserveCapacity(typeDTOs.count)

            for typeDTO in typeDTOs {
                try checkCancelled()
                let type = try upsertExperienceType(from: typeDTO, experience: experience, in: ctx)
                newTypes.append(type)
            }

            try checkCancelledBeforeRelationshipWrite()
            experience.experience_types = newTypes
        }

        return experience
    }

    @discardableResult
    nonisolated static func upsertExperienceOperationHoursNormal(
        from dto: ExperienceOperationHoursNormalDTO,
        experience: Experience,
        in ctx: ModelContext
    ) throws -> ExperienceOperationHoursNormal {

        try checkCancelled()

        let hours = try fetchOrInsert(ExperienceOperationHoursNormal.self, id: dto.id, in: ctx) {
            ExperienceOperationHoursNormal(id: dto.id)
        }

        if hours.id != dto.id { hours.id = dto.id }
        if hours.day_of_week != dto.day_of_week { hours.day_of_week = dto.day_of_week }
        hours.end_times = dto.end_times ?? hours.end_times
        hours.experience_id = dto.experience_id ?? experience.id
        if hours.increment != dto.increment { hours.increment = dto.increment }
        hours.start_times = dto.start_times ?? hours.start_times
        return hours
    }

    @discardableResult
    nonisolated static func upsertExperiencePrice(
        from dto: ExperiencePriceDTO,
        experience: Experience,
        in ctx: ModelContext
    ) throws -> ExperiencePrice {

        try checkCancelled()

        let price = try fetchOrInsert(ExperiencePrice.self, id: dto.id, in: ctx) {
            ExperiencePrice(id: dto.id)
        }

        if price.id != dto.id { price.id = dto.id }
        if price.active != dto.active { price.active = dto.active }
        if price.age_range != dto.age_range { price.age_range = dto.age_range }
        if price.experience_economics != dto.experience_economics { price.experience_economics = dto.experience_economics }
        price.experience_id = dto.experience_id ?? experience.id
        if price.guest_increment != dto.guest_increment { price.guest_increment = dto.guest_increment }
        if price.incentive_type_id != dto.incentive_type_id { price.incentive_type_id = dto.incentive_type_id }
        if price.list_price != dto.list_price { price.list_price = dto.list_price }
        if price.max_count != dto.max_count { price.max_count = dto.max_count }
        if price.min_count != dto.min_count { price.min_count = dto.min_count }
        if price.price != dto.price { price.price = dto.price }
        if price.pricing_mode != dto.pricing_mode { price.pricing_mode = dto.pricing_mode }
        if price.price_type != dto.price_type { price.price_type = dto.price_type }
        if price.stripe_product_price_id != dto.stripe_product_price_id { price.stripe_product_price_id = dto.stripe_product_price_id }
        return price
    }

    @discardableResult
    nonisolated static func upsertExperienceType(
        from dto: ExperienceTypeDTO,
        experience: Experience,
        in ctx: ModelContext
    ) throws -> ExperienceType {

        try checkCancelled()

        let type = try fetchOrInsert(ExperienceType.self, id: dto.id, in: ctx) {
            ExperienceType(id: dto.id)
        }

        if type.id != dto.id { type.id = dto.id }
        if type.filter_order != dto.filter_order { type.filter_order = dto.filter_order }
        if type.filter_visible != dto.filter_visible { type.filter_visible = dto.filter_visible }
        if type.highlight != dto.highlight { type.highlight = dto.highlight }
        if type.home_order != dto.home_order { type.home_order = dto.home_order }
        if type.home_visible != dto.home_visible { type.home_visible = dto.home_visible }
        if type.icon_url != dto.icon_url { type.icon_url = dto.icon_url }
        if type.image_url != dto.image_url { type.image_url = dto.image_url }
        if type.market_id != dto.market_id { type.market_id = dto.market_id }
        if type.preferabli_market_trait_id != dto.preferabli_market_trait_id { type.preferabli_market_trait_id = dto.preferabli_market_trait_id }
        if type.name != dto.name { type.name = dto.name }
        return type
    }

    // MARK: Venue

    @discardableResult
    nonisolated static func upsertVenue(from dto: VenueDTO, in ctx: ModelContext) throws -> Venue? {
        // Single-venue/search responses contain the same trait graph as market lists.
        // Keep both entry points on the same persistence path so categories are never skipped.
        let batch = try VenueUpsertBatch(venueDTOs: [dto], market: nil, in: ctx)
        return try upsertVenue(from: dto, market: nil, batch: batch, in: ctx)
    }

    nonisolated static func deleteVenuesNotInBatch(
        _ keep: Set<Int>,
        rootMarket: Market,
        in ctx: ModelContext
    ) throws {
        try checkCancelled()

        let hierarchyIDs = collectMarketHierarchyIDs(from: rootMarket)

        guard !hierarchyIDs.isEmpty else { return }

        let existing = try ctx.fetch(FetchDescriptor<Venue>())

        for venue in existing {
            try checkCancelled()

            if keep.contains(venue.id) {
                continue
            }

            let venueMarketIDs = Set(venue.market_ids_cache)

            // If cache is empty, do NOT delete. Safer than nuking unknown legacy rows.
            if venueMarketIDs.isEmpty {
                continue
            }

            let isInThisHierarchy = !venueMarketIDs.isDisjoint(with: hierarchyIDs)
            let isOnlyInThisHierarchy = venueMarketIDs.isSubset(of: hierarchyIDs)

            if isInThisHierarchy && isOnlyInThisHierarchy {
                try checkCancelledBeforeRelationshipWrite()
                venue.isTombstoned = true
            }
        }
    }

    nonisolated private static func collectMarketHierarchyIDs(from market: Market) -> Set<Int> {
        var ids = Set<Int>()

        func walk(_ market: Market) {
            ids.insert(market.id)

            for child in market.submarkets {
                walk(child)
            }
        }

        walk(market)
        return ids
    }
    
    @discardableResult
    nonisolated static func upsertVenue(
        from dto: VenueDTO,
        market: Market?,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> Venue? {
        try checkCancelled()

        guard let name = dto.name else {
            return nil
        }

        let v = try cachedVenue(
            id: dto.id,
            name: name,
            batch: batch,
            in: ctx
        )

        if v.name != name { v.name = name }

        // MARK: - Fields

        if v.status != dto.status { v.status = dto.status }
        if v.address_l1 != dto.address_l1 { v.address_l1 = dto.address_l1 }
        if v.address_l2 != dto.address_l2 { v.address_l2 = dto.address_l2 }
        if v.city != dto.city { v.city = dto.city }
        if v.country != dto.country { v.country = dto.country }
        if v.display_name != dto.display_name { v.display_name = dto.display_name }

        if v.lat != dto.lat { v.lat = dto.lat }
        if v.lon != dto.lon { v.lon = dto.lon }

        if v.primary_inventory_id != dto.primary_inventory_id { v.primary_inventory_id = dto.primary_inventory_id }
        if v.featured_collection_id != dto.featured_collection_id { v.featured_collection_id = dto.featured_collection_id }

        if v.is_virtual != dto.is_virtual { v.is_virtual = dto.is_virtual }

        if v.phone != dto.phone { v.phone = dto.phone }
        if v.email_address != dto.email_address { v.email_address = dto.email_address }
        if v.state != dto.state { v.state = dto.state }
        if v.url != dto.url { v.url = dto.url }

        if v.url_facebook != dto.url_facebook { v.url_facebook = dto.url_facebook }
        if v.url_instagram != dto.url_instagram { v.url_instagram = dto.url_instagram }
        if v.url_twitter != dto.url_twitter { v.url_twitter = dto.url_twitter }
        if v.url_youtube != dto.url_youtube { v.url_youtube = dto.url_youtube }
        if v.reservations_provider_enabled != dto.reservations_provider_enabled { v.reservations_provider_enabled = dto.reservations_provider_enabled }
        
        if v.zip_code != dto.zip_code { v.zip_code = dto.zip_code }
        if v.notes != dto.notes { v.notes = dto.notes }

        if v.is_partner != dto.is_partner { v.is_partner = dto.is_partner }
        
        if v.isTombstoned { v.isTombstoned = false }


        // MARK: - Market cache

        let dtoMarketIDs = dto.market_ids ?? []
        let newMarketIDs = Array(
            Set(dtoMarketIDs).union([market?.id].compactMap { $0 })
        ).sorted()

        if v.market_ids_cache != newMarketIDs {
            v.market_ids_cache = newMarketIDs
        }

        // MARK: - Media pointers

        if let video = dto.video {
            let media = try cachedMedia(from: video, batch: batch, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if v.video !== media { v.video = media }
        } else if v.video != nil {
            try checkCancelledBeforeRelationshipWrite()
            v.video = nil
        }

        if let logo = dto.logo {
            let media = try cachedMedia(from: logo, batch: batch, in: ctx)
            media.mime_type = "image/png"

            try checkCancelledBeforeRelationshipWrite()
            if v.logo !== media { v.logo = media }
        } else if v.logo != nil {
            try checkCancelledBeforeRelationshipWrite()
            v.logo = nil
        }

        if let primary = dto.primary_image {
            let media = try cachedMedia(from: primary, batch: batch, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if v.primary_image !== media { v.primary_image = media }
        } else if v.primary_image != nil {
            try checkCancelledBeforeRelationshipWrite()
            v.primary_image = nil
        }

        // MARK: - Venue <-> MarketTrait

        if let venueTraitDTOs = dto.market_trait_associations {
            let scopeMarketID = market?.id

            let resolved: [(order: Int?, trait: MarketTraitDTO)] =
                venueTraitDTOs.compactMap { row in
                    guard let trait = row.market_trait else {
                        return nil
                    }

                    return (
                        order: row.order,
                        trait: trait
                    )
                }

            let keepKeys = Set(
                resolved.map {
                    VenueMarketTrait.makeKey(
                        venueID: v.id,
                        marketID: scopeMarketID,
                        traitID: $0.trait.id
                    )
                }
            )

            // Do not physically delete missing associations. A different ModelContext
            // may still hold the corresponding VenueMarketTrait instance.
            for link in v.venue_market_traits
            where link.market_id == scopeMarketID {
                try checkCancelled()

                let shouldBeTombstoned = !keepKeys.contains(link.key)

                if link.isTombstoned != shouldBeTombstoned {
                    link.isTombstoned = shouldBeTombstoned
                }
            }

            for (order, traitDTO) in resolved {
                try checkCancelled()

                let trait = try cachedMarketTrait(
                    from: traitDTO,
                    batch: batch,
                    in: ctx
                )

                let key = VenueMarketTrait.makeKey(
                    venueID: v.id,
                    marketID: scopeMarketID,
                    traitID: trait.id
                )

                let link = try cachedVenueMarketTrait(
                    key: key,
                    venue: v,
                    trait: trait,
                    marketID: scopeMarketID,
                    batch: batch,
                    in: ctx
                )

                if link.order != order {
                    link.order = order
                }

                if link.isTombstoned {
                    link.isTombstoned = false
                }
            }
        }

        // MARK: - Relationship lists

        if let imgs = dto.images {
            let keepKeys = Set(
                imgs.map { VenueImage.makeKey(venueID: v.id, mediaID: $0.id) }
            )

            for link in v.venue_images {
                try checkCancelled()
                let shouldBeTombstoned = !keepKeys.contains(link.key)
                if link.isTombstoned != shouldBeTombstoned {
                    link.isTombstoned = shouldBeTombstoned
                }
            }

            for (order, img) in imgs.enumerated() {
                try checkCancelled()
                let media = try cachedMedia(from: img, batch: batch, in: ctx)
                let key = VenueImage.makeKey(venueID: v.id, mediaID: media.id)
                let link = try cachedVenueImage(
                    key: key,
                    order: order,
                    venue: v,
                    media: media,
                    batch: batch,
                    in: ctx
                )

                try checkCancelledBeforeRelationshipWrite()
                if !v.venue_images.contains(where: { $0.key == link.key }) {
                    v.venue_images.append(link)
                }
            }
        }

        if let hrs = dto.hours {
            var newHours: [VenueHour] = []
            newHours.reserveCapacity(hrs.count)

            for h in hrs {
                try checkCancelled()
                newHours.append(try cachedVenueHour(from: h, batch: batch, in: ctx))
            }

            if !sameIntIDs(v.hours, newHours) {
                try checkCancelledBeforeRelationshipWrite()
                v.hours = newHours
            }
        }

        if let dms = dto.active_delivery_methods {
            var newDms: [DeliveryMethod] = []
            newDms.reserveCapacity(dms.count)

            for dm in dms {
                try checkCancelled()
                newDms.append(try cachedDeliveryMethod(from: dm, batch: batch, in: ctx))
            }

            if !sameIntIDs(v.active_delivery_methods, newDms) {
                try checkCancelledBeforeRelationshipWrite()
                v.active_delivery_methods = newDms
            }
        }

        return v
    }

    @discardableResult
    nonisolated static func upsertVenueHour(from dto: VenueHourDTO, in ctx: ModelContext) throws -> VenueHour {

        try checkCancelled()

        let h = try fetchOrInsert(VenueHour.self, id: dto.id, in: ctx) { VenueHour(id: dto.id) }
        if h.weekday != dto.weekday { h.weekday = dto.weekday }
        if h.open_time != dto.open_time { h.open_time = dto.open_time }
        if h.close_time != dto.close_time { h.close_time = dto.close_time }
        if h.is_closed != dto.is_closed { h.is_closed = dto.is_closed }
        return h
    }

    @discardableResult
    nonisolated static func upsertDeliveryMethod(from dto: DeliveryMethodDTO, in ctx: ModelContext) throws -> DeliveryMethod {

        try checkCancelled()

        let d = try fetchOrInsert(DeliveryMethod.self, id: dto.id, in: ctx) { DeliveryMethod(id: dto.id) }
        if d.shipping_type != dto.shipping_type { d.shipping_type = dto.shipping_type }
        if d.state_abbreviation != dto.state_abbreviation { d.state_abbreviation = dto.state_abbreviation }
        if d.state_display_name != dto.state_display_name { d.state_display_name = dto.state_display_name }
        if d.country != dto.country { d.country = dto.country }
        if d.shipping_cost_note != dto.shipping_cost_note { d.shipping_cost_note = dto.shipping_cost_note }
        if d.shipping_speed_note != dto.shipping_speed_note { d.shipping_speed_note = dto.shipping_speed_note }
        return d
    }

    // MARK: Collection tree

    @discardableResult
    nonisolated static func upsertCollection(from dto: CollectionDTO, in ctx: ModelContext) throws -> Collection {

        try checkCancelled()

        let c = try fetchOrInsert(Collection.self, id: dto.id, in: ctx) { Collection(id: dto.id) }

        if c.channel_id != dto.channel_id { c.channel_id = dto.channel_id }
        if c.sort_channel_id != dto.sort_channel_id { c.sort_channel_id = dto.sort_channel_id }
        if c.code != dto.code { c.code = dto.code }
        if c.desc != dto.description { c.desc = dto.description }
        if c.end_date != dto.end_date { c.end_date = dto.end_date }
        c.updated_at = dto.updated_at ?? c.updated_at
        if c.auto_wili != dto.auto_wili { c.auto_wili = dto.auto_wili }
        if c.is_pinned != dto.is_pinned { c.is_pinned = dto.is_pinned }
        if c.display_time != dto.display_time { c.display_time = dto.display_time }
        if c.is_browsable != dto.is_browsable { c.is_browsable = dto.is_browsable }
        if c.is_my_cellar != dto.is_my_cellar { c.is_my_cellar = dto.is_my_cellar }
        if c.lbs_order != dto.lbs_order { c.lbs_order = dto.lbs_order }
        if c.product_count != dto.product_count { c.product_count = dto.product_count }
        if c.name != dto.name { c.name = dto.name }
        if c.badge_method != dto.badge_method { c.badge_method = dto.badge_method }
        if c.currency != dto.currency { c.currency = dto.currency }
        if c.timezone != dto.timezone { c.timezone = dto.timezone }
        if c.published != dto.published { c.published = dto.published }
        if c.archived != dto.archived { c.archived = dto.archived }
        if c.display_price != dto.display_price { c.display_price = dto.display_price }
        if c.display_quantity != dto.display_quantity { c.display_quantity = dto.display_quantity }
        if c.display_bin != dto.display_bin { c.display_bin = dto.display_bin }
        if c.has_predict_order != dto.has_predict_order { c.has_predict_order = dto.has_predict_order }
        if c.is_randomized != dto.is_randomized { c.is_randomized = dto.is_randomized }
        if c.display_group_headings != dto.display_group_headings { c.display_group_headings = dto.display_group_headings }
        if c.is_blind != dto.is_blind { c.is_blind = dto.is_blind }
        if c.start_date != dto.start_date { c.start_date = dto.start_date }
        c.created_at = dto.created_at ?? c.created_at
        if c.venue_id != dto.venue_id { c.venue_id = dto.venue_id }
        if c.sort_channel_name != dto.sort_channel_name { c.sort_channel_name = dto.sort_channel_name }
        if c.location_based_recs != dto.location_based_recs { c.location_based_recs = dto.location_based_recs }
        // Primary image (fix duplicated block + handle nil)
        if let img = dto.primary_image {
            try checkCancelled()
            let media = try upsertMedia(from: img, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if c.primary_image !== media { c.primary_image = media }
        } else {
            try checkCancelledBeforeRelationshipWrite()
            c.primary_image = nil
        }

        if let vers = dto.versions {
            var newVers: [CollectionVersion] = []
            newVers.reserveCapacity(vers.count)

            for ver in vers {
                try checkCancelled()
                newVers.append(try upsertCollectionVersion(from: ver, collection: c, in: ctx))
            }

            try checkCancelledBeforeRelationshipWrite()
            c.versions = newVers
        }

        return c
    }

    // MARK: - CollectionVersion / CollectionGroup / CollectionOrder

    @discardableResult
    nonisolated static func upsertCollectionVersion(
        from dto: CollectionVersionDTO,
        collection: Collection,
        in ctx: ModelContext
    ) throws -> CollectionVersion {

        try checkCancelled()

        let v = try fetchOrInsert(CollectionVersion.self, id: dto.id, in: ctx) {
            CollectionVersion(id: dto.id, collection: collection)
        }

        v.created_at = dto.created_at ?? v.created_at
        v.updated_at = dto.updated_at ?? v.updated_at
        if v.name != dto.name { v.name = dto.name }
        if v.order != dto.order { v.order = dto.order }
        try checkCancelledBeforeRelationshipWrite()
        if v.collection.id != collection.id {
            v.collection = collection
        }

        if let groupDTOs = dto.groups {
            var newGroups: [CollectionGroup] = []
            newGroups.reserveCapacity(groupDTOs.count)

            for g in groupDTOs {
                try checkCancelled()
                newGroups.append(try upsertCollectionGroup(from: g, version: v, in: ctx))
            }

            try checkCancelledBeforeRelationshipWrite()
            v.groups = newGroups
        }

        return v
    }

    @discardableResult
    nonisolated static func upsertCollectionGroup(
        from dto: CollectionGroupDTO,
        version: CollectionVersion,
        in ctx: ModelContext
    ) throws -> CollectionGroup {

        try checkCancelled()

        let g = try fetchOrInsert(CollectionGroup.self, id: dto.id, in: ctx) {
            CollectionGroup(id: dto.id, version: version)
        }

        g.created_at = dto.created_at ?? g.created_at
        g.updated_at = dto.updated_at ?? g.updated_at
        if g.name != dto.name { g.name = dto.name }
        if g.order != dto.order { g.order = dto.order }
        if g.orderings_count != dto.orderings_count { g.orderings_count = dto.orderings_count }
        try checkCancelledBeforeRelationshipWrite()
        if g.version.id != version.id {
            g.version = version
        }

        return g
    }

    @discardableResult
    nonisolated static func upsertCollectionOrder(
        from dto: CollectionOrderDTO,
        group: CollectionGroup,
        tag: Tag,
        in ctx: ModelContext
    ) throws -> CollectionOrder {

        try checkCancelled()

        let o = try fetchOrInsert(CollectionOrder.self, id: dto.id, in: ctx) {
            CollectionOrder(
                id: dto.id,
                tag_id: tag.id,
                order: dto.order,
                group: group,
                tag: tag
            )
        }

        o.created_at = dto.created_at ?? o.created_at
        o.updated_at = dto.updated_at ?? o.updated_at
        if o.order != dto.order { o.order = dto.order }
        // inside Storage.upsertCollectionOrder(from:group:tag:in:)
        o.collectionID = group.version.collection.id
        o.groupID      = group.id
        o.productID    = tag.variant.product.id
        o.tagCreatedAt = tag.created_at
        o.tagTypeRaw   = tag.tag_type?.getDatabaseName()
        o.year         = (tag.variant.year > 0) ? tag.variant.year : nil
        o.searchableRaw = tag.searchableContent   // compute once, store once

        try checkCancelledBeforeRelationshipWrite()
        if o.group.id != group.id { o.group = group }
        if o.tag.id != tag.id { o.tag = tag }
        o.tag_id = tag.id

        return o
    }

    @discardableResult
    nonisolated static func upsertCollectionTrait(from dto: CollectionTraitDTO, in ctx: ModelContext) throws -> CollectionTrait {

        try checkCancelled()

        let t = try fetchOrInsert(CollectionTrait.self, id: dto.id, in: ctx) { CollectionTrait(id: dto.id) }
        if t.name != dto.name { t.name = dto.name }
        if t.order != dto.order { t.order = dto.order }
        if t.restrict_to_ring_it != dto.restrict_to_ring_it { t.restrict_to_ring_it = dto.restrict_to_ring_it }
        return t
    }

    // MARK: Profile & ProfileStyle

    @discardableResult
    nonisolated static func upsertProfile(from dto: ProfileDTO, in ctx: ModelContext) throws -> Profile {

        try checkCancelled()

        let p = try fetchOrInsert(Profile.self, id: dto.id, in: ctx) { Profile(id: dto.id) }

        if p.user_id != dto.user_id { p.user_id = dto.user_id }
        if p.customer_id != dto.customer_id { p.customer_id = dto.customer_id }
        if p.score != dto.score { p.score = dto.score }
        if p.score_red != dto.score_red { p.score_red = dto.score_red }
        if p.score_white != dto.score_white { p.score_white = dto.score_white }
        if p.score_rose != dto.score_rose { p.score_rose = dto.score_rose }
        if p.score_sparkling != dto.score_sparkling { p.score_sparkling = dto.score_sparkling }
        if p.score_fortified != dto.score_fortified { p.score_fortified = dto.score_fortified }
        if p.score_whiskey != dto.score_whiskey { p.score_whiskey = dto.score_whiskey }
        if p.score_tequila != dto.score_tequila { p.score_tequila = dto.score_tequila }
        if p.score_vodka != dto.score_vodka { p.score_vodka = dto.score_vodka }
        if p.score_gin != dto.score_gin { p.score_gin = dto.score_gin }
        if p.score_rum != dto.score_rum { p.score_rum = dto.score_rum }
        if p.score_sake != dto.score_sake { p.score_sake = dto.score_sake }
        if p.score_cocktail != dto.score_cocktail { p.score_cocktail = dto.score_cocktail }
        if p.score_beer != dto.score_beer { p.score_beer = dto.score_beer }
        if p.score_cheese != dto.score_cheese { p.score_cheese = dto.score_cheese }
        p.created_at = dto.created_at ?? p.created_at
        p.updated_at = dto.updated_at ?? p.updated_at
        for pStyle in dto.preference_styles {
            try checkCancelled()
            _ = try upsertProfileStyle(from: pStyle, profile: p, in: ctx)
        }

        return p
    }

    @discardableResult
    nonisolated static func upsertProfileStyle(from dto: ProfileStyleDTO, profile: Profile, in ctx: ModelContext) throws -> ProfileStyle {

        try checkCancelled()

        let ps = try fetchOrInsert(ProfileStyle.self, id: dto.id, in: ctx) {
            ProfileStyle(id: dto.id, style_id: dto.style_id)
        }

        if ps.conflict != dto.conflict { ps.conflict = dto.conflict }
        if ps.order_profile != dto.order_profile { ps.order_profile = dto.order_profile }
        if ps.order_recommend != dto.order_recommend { ps.order_recommend = dto.order_recommend }
        if ps.rating != dto.rating { ps.rating = dto.rating }
        if ps.strength != dto.strength { ps.strength = dto.strength }
        if ps.style_id != dto.style_id { ps.style_id = dto.style_id }
        if ps.recommend != dto.recommend { ps.recommend = dto.recommend }
        if ps.refine != dto.refine { ps.refine = dto.refine }
        if ps.keywords != dto.keywords { ps.keywords = dto.keywords }
        ps.created_at = dto.created_at ?? ps.created_at
        ps.updated_at = dto.updated_at ?? ps.updated_at
        try checkCancelledBeforeRelationshipWrite()
        ps.profile = profile

        if let s = dto.style {
            try checkCancelled()
            let style = try upsertStyle(from: s, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            ps.style = style
        }

        return ps
    }

    // MARK: UserCollection

    @discardableResult
    nonisolated static func upsertUserCollection(from dto: UserCollectionDTO, in ctx: ModelContext) throws -> UserCollection {

        try checkCancelled()

        let collection = try upsertCollection(from: dto.collection, in: ctx)
        let uc = try fetchOrInsert(UserCollection.self, id: dto.id, in: ctx) {
            UserCollection(id: dto.id, collection_id: dto.collection_id, collection: collection)
        }

        if uc.relationship_type != dto.relationship_type { uc.relationship_type = dto.relationship_type }
        uc.created_at = dto.created_at ?? uc.created_at
        uc.updated_at = dto.updated_at ?? uc.updated_at
        try checkCancelledBeforeRelationshipWrite()
        if uc.collection.id != collection.id { uc.collection = collection }

        return uc
    }

    // MARK: Food

    @discardableResult
    nonisolated static func upsertFood(from dto: FoodDTO, in ctx: ModelContext) throws -> Food {

        try checkCancelled()

        let f = try fetchOrInsert(Food.self, id: dto.id, in: ctx) { Food(id: dto.id) }
        if f.name != dto.name { f.name = dto.name }
        if f.keywords != dto.keywords { f.keywords = dto.keywords }
        f.created_at = dto.created_at ?? f.created_at
        f.updated_at = dto.updated_at ?? f.updated_at
        if f.food_category_id != dto.food_category_id { f.food_category_id = dto.food_category_id }
        if f.food_category_name != dto.food_category_name { f.food_category_name = dto.food_category_name }
        if f.food_category_icon_svg_url != dto.food_category_icon_svg_url { f.food_category_icon_svg_url = dto.food_category_icon_svg_url }
        if f.food_category_url != dto.food_category_url { f.food_category_url = dto.food_category_url }
        if f.primary_image_url != dto.primary_image_url { f.primary_image_url = dto.primary_image_url }
        if f.desc != dto.description { f.desc = dto.description }
        return f
    }

    // MARK: - Customer

    @discardableResult
    nonisolated static func upsertCustomer(from dto: CustomerDTO, in ctx: ModelContext) throws -> Customer {

        try checkCancelled()

        let c = try fetchOrInsert(Customer.self, id: dto.id, in: ctx) { Customer(id: dto.id) }
        c.created_at = dto.created_at ?? c.created_at
        c.updated_at = dto.updated_at ?? c.updated_at
        if c.avatar_url != dto.avatar_url { c.avatar_url = dto.avatar_url }
        if c.merchant_user_email_address != dto.merchant_user_email_address { c.merchant_user_email_address = dto.merchant_user_email_address }
        if c.merchant_user_id != dto.merchant_user_id { c.merchant_user_id = dto.merchant_user_id }
        if c.merchant_user_name != dto.merchant_user_name { c.merchant_user_name = dto.merchant_user_name }
        if c.merchant_user_display_name != dto.merchant_user_display_name { c.merchant_user_display_name = dto.merchant_user_display_name }
        if c.role != dto.role { c.role = dto.role }
        return c
    }

    // MARK: - Location

    @discardableResult
    nonisolated static func upsertLocation(from dto: LocationDTO, in ctx: ModelContext) throws -> Location {

        try checkCancelled()

        let l = try fetchOrInsert(Location.self, id: dto.id, in: ctx) { Location(id: dto.id) }
        l.created_at = dto.created_at ?? l.created_at
        l.updated_at = dto.updated_at ?? l.updated_at
        if let lat = dto.latitude { l.latitude = lat }
        if let lon = dto.longitude { l.longitude = lon }
        if let zip = dto.zip_code { l.zip_code = zip }
        if let country_code = dto.country_code { l.country_code = country_code }

        return l
    }

    // MARK: - Reservation

    // MARK: - Reservation

    @discardableResult
    nonisolated static func upsertReservation(from dto: ReservationDTO, in ctx: ModelContext) throws -> Reservation {

        try checkCancelled()

        let r = try fetchOrInsert(Reservation.self, id: dto.id, in: ctx) {
            Reservation(id: dto.id)
        }

        try checkCancelled()

        if r.id != dto.id { r.id = dto.id }
        // MARK: - Top-level fields
        if r.customer_slug != dto.customer_slug { r.customer_slug = dto.customer_slug }
        if r.date != Storage.normalizeAPIDateString(dto.date) { r.date = Storage.normalizeAPIDateString(dto.date) }
        if r.status != dto.status { r.status = dto.status }
        r.requested_times = dto.requested_times ?? r.requested_times
        r.times_available = dto.times_available ?? r.times_available
        // MARK: - Brand snapshot
        if let brandDTO = dto.brand {
            r.brand_id = brandDTO.id
            r.venue_id = brandDTO.venue_id
            if r.brand_name != brandDTO.name { r.brand_name = brandDTO.name }
            if r.brand_logo_image_url != brandDTO.logo_image_url { r.brand_logo_image_url = brandDTO.logo_image_url }
        }

        // MARK: - Experience snapshot
        if let experienceDTO = dto.experience {
            r.experience_id = experienceDTO.id
            if r.experience_name != experienceDTO.name { r.experience_name = experienceDTO.name }
            if r.experience_header_image_url != experienceDTO.header_image_url { r.experience_header_image_url = experienceDTO.header_image_url }
            if r.experience_preferabli_image_url != experienceDTO.preferabli_image_url { r.experience_preferabli_image_url = experienceDTO.preferabli_image_url }
        }

        // MARK: - Booking snapshot
        if let bookingDTO = dto.concierge_reservation_booking {
            if r.booking_id != bookingDTO.id { r.booking_id = bookingDTO.id }
            if r.booking_account_id != bookingDTO.account_id { r.booking_account_id = bookingDTO.account_id }
            if r.booking_confirmation_ref != bookingDTO.booking_confirmation_ref { r.booking_confirmation_ref = bookingDTO.booking_confirmation_ref }
            if r.booking_group_lead != bookingDTO.group_lead { r.booking_group_lead = bookingDTO.group_lead }
            if r.booking_meeting_address != bookingDTO.meeting_address { r.booking_meeting_address = bookingDTO.meeting_address }
            if r.booking_type != bookingDTO.booking_type { r.booking_type = bookingDTO.booking_type }
            if r.booking_brand_id != bookingDTO.brand_id { r.booking_brand_id = bookingDTO.brand_id }
            if r.booking_venue_id != bookingDTO.venue_id { r.booking_venue_id = bookingDTO.venue_id }
            if r.booking_confirmed_time != bookingDTO.confirmed_time { r.booking_confirmed_time = bookingDTO.confirmed_time }
            if r.booking_created_on != Storage.parseDate(bookingDTO.created_on) { r.booking_created_on = Storage.parseDate(bookingDTO.created_on) }
            if r.booking_updated_on != Storage.parseDate(bookingDTO.updated_on) { r.booking_updated_on = Storage.parseDate(bookingDTO.updated_on) }
            if r.booking_customer_slug != bookingDTO.customer_slug { r.booking_customer_slug = bookingDTO.customer_slug }
            if r.booking_date != Storage.normalizeAPIDateString(bookingDTO.date) { r.booking_date = Storage.normalizeAPIDateString(bookingDTO.date) }
            if r.booking_experience_id != bookingDTO.experience_id { r.booking_experience_id = bookingDTO.experience_id }
            if r.booking_modification_link != bookingDTO.modification_link { r.booking_modification_link = bookingDTO.modification_link }
            if r.booking_payment_method_id != bookingDTO.payment_method_id { r.booking_payment_method_id = bookingDTO.payment_method_id }
            if r.booking_request_id != bookingDTO.request_id { r.booking_request_id = bookingDTO.request_id }
            if r.booking_specific_requests != bookingDTO.specific_requests { r.booking_specific_requests = bookingDTO.specific_requests }
            if r.booking_status != bookingDTO.status { r.booking_status = bookingDTO.status }
            if dto.experience == nil, let bookingExperienceDTO = bookingDTO.experience {
                r.experience_id = bookingExperienceDTO.id
                if r.experience_name != bookingExperienceDTO.name { r.experience_name = bookingExperienceDTO.name }
                if r.experience_header_image_url != bookingExperienceDTO.header_image_url { r.experience_header_image_url = bookingExperienceDTO.header_image_url }
                if r.experience_preferabli_image_url != bookingExperienceDTO.preferabli_image_url { r.experience_preferabli_image_url = bookingExperienceDTO.preferabli_image_url }
            }
        }

        // MARK: - Request guests
        if let guestDTOs = dto.concierge_reservation_request_guests {
            var newGuests: [ReservationRequestGuest] = []
            newGuests.reserveCapacity(guestDTOs.count)

            for (index, guestDTO) in guestDTOs.enumerated() {
                try checkCancelled()
                let guest = try upsertReservationRequestGuest(
                    from: guestDTO,
                    reservation: r,
                    index: index,
                    in: ctx
                )
                newGuests.append(guest)
            }

            try checkCancelledBeforeRelationshipWrite()
            r.request_guests = newGuests
        }

        return r
    }

    @discardableResult
    nonisolated static func upsertReservationRequestGuest(
        from dto: ReservationRequestGuestDTO,
        reservation: Reservation,
        index: Int,
        in ctx: ModelContext
    ) throws -> ReservationRequestGuest {

        try checkCancelled()

        let key = ReservationRequestGuest.makeKey(
            reservationID: reservation.id,
            experiencePriceID: dto.experience_price_id,
            index: index
        )

        let guest: ReservationRequestGuest
        if let existing = try Storage.fetchByKey(ReservationRequestGuest.self, key: key, in: ctx) {
            guest = existing
        } else {
            let created = ReservationRequestGuest(key: key)
            ctx.insert(created)
            guest = created
        }

        guest.key = key
        guest.reservation_id = reservation.id
        if guest.concierge_reservation_request != dto.concierge_reservation_request { guest.concierge_reservation_request = dto.concierge_reservation_request }
        if guest.experience_price_id != dto.experience_price_id { guest.experience_price_id = dto.experience_price_id }
        if guest.quantity != dto.quantity { guest.quantity = dto.quantity }
        if let priceDTO = dto.experience_price {
            if guest.price_active != priceDTO.active { guest.price_active = priceDTO.active }
            if guest.price_age_range != priceDTO.age_range { guest.price_age_range = priceDTO.age_range }
            if guest.price_experience_economics != priceDTO.experience_economics { guest.price_experience_economics = priceDTO.experience_economics }
            if guest.price_experience_id != priceDTO.experience_id { guest.price_experience_id = priceDTO.experience_id }
            if guest.price_guest_increment != priceDTO.guest_increment { guest.price_guest_increment = priceDTO.guest_increment }
            if guest.price_pricing_mode != priceDTO.pricing_mode { guest.price_pricing_mode = priceDTO.pricing_mode }
            if guest.price_incentive_type_id != priceDTO.incentive_type_id { guest.price_incentive_type_id = priceDTO.incentive_type_id }
            if guest.price_list_price != priceDTO.list_price { guest.price_list_price = priceDTO.list_price }
            if guest.price_max_count != priceDTO.max_count { guest.price_max_count = priceDTO.max_count }
            if guest.price_min_count != priceDTO.min_count { guest.price_min_count = priceDTO.min_count }
            if guest.price_price != priceDTO.price { guest.price_price = priceDTO.price }
            if guest.price_price_type != priceDTO.price_type { guest.price_price_type = priceDTO.price_type }
            if guest.price_stripe_product_price_id != priceDTO.stripe_product_price_id { guest.price_stripe_product_price_id = priceDTO.stripe_product_price_id }
        }

        return guest
    }
    

    // MARK: - Style

    @discardableResult
    nonisolated static func upsertStyle(from dto: StyleDTO, profile_style: ProfileStyle? = nil, in ctx: ModelContext) throws -> Style {

        try checkCancelled()

        let s = try fetchOrInsert(Style.self, id: dto.id, in: ctx) { Style(id: dto.id, type: dto.type) }

        s.created_at = dto.created_at ?? s.created_at
        s.updated_at = dto.updated_at ?? s.updated_at
        if s.desc != dto.description { s.desc = dto.description }
        if s.name != dto.name { s.name = dto.name }
        if s.type != dto.type { s.type = dto.type }
        if s.primary_image_url != dto.primary_image_url { s.primary_image_url = dto.primary_image_url }
        if s.product_category != dto.product_category { s.product_category = dto.product_category }
        if s.is_global != dto.is_global { s.is_global = dto.is_global }
        if s.show_map != dto.show_map { s.show_map = dto.show_map }
        // Relationship pointer write
        if let ps = profile_style {
            try checkCancelledBeforeRelationshipWrite()
            ps.style = s
        }

        // Source-of-truth replacement: build then assign
        var newLocations: [Location] = []
        newLocations.reserveCapacity(dto.locations.count)

        for locationDTO in dto.locations {
            try checkCancelled()
            newLocations.append(try upsertLocation(from: locationDTO, in: ctx))
        }

        try checkCancelledBeforeRelationshipWrite()
        s.locations = newLocations

        return s
    }

    // MARK: - FoodCategory

    @discardableResult
    nonisolated static func upsertFoodCategory(from dto: FoodCategoryDTO, in ctx: ModelContext) throws -> FoodCategory {

        try checkCancelled()

        let fc = try fetchOrInsert(FoodCategory.self, id: dto.id, in: ctx) { FoodCategory(id: dto.id) }
        fc.created_at = dto.created_at ?? fc.created_at
        fc.updated_at = dto.updated_at ?? fc.updated_at
        if fc.name != dto.name { fc.name = dto.name }
        if fc.icon_url != dto.icon_url { fc.icon_url = dto.icon_url }
        if fc.icon_svg_url != dto.icon_svg_url { fc.icon_svg_url = dto.icon_svg_url }
        return fc
    }

    /// Fetch (or create) a Search row by its `text`. Your model has no `id`.
    private static func fetchSearchByText(_ text: String, in ctx: ModelContext) throws -> Search? {
        var fd = FetchDescriptor<Search>(predicate: #Predicate<Search> { $0.text == text })
        fd.fetchLimit = 1
        return try ctx.fetch(fd).first
    }

    @discardableResult
    static func upsertSearch(from dto: SearchDTO, in ctx: ModelContext) throws -> Search {

        try checkCancelled()

        if let existing = try fetchSearchByText(dto.text, in: ctx) {
            if let cnt = dto.count { existing.count = cnt }
            if let d = dto.last_searched { existing.last_searched = d }
            return existing
        }

        let new = Search(
            count: dto.count ?? 0,
            last_searched: dto.last_searched ?? Date(),
            text: dto.text
        )
        ctx.insert(new)
        return new
    }

    // MARK: - PreferabliUser

    @discardableResult
    nonisolated static func upsertPreferabliUser(from dto: PreferabliUserDTO, in ctx: ModelContext) throws -> PreferabliUser {

        try checkCancelled()

        let u = try fetchOrInsert(PreferabliUser.self, id: dto.id, in: ctx) { PreferabliUser(id: dto.id) }

        u.created_at = dto.created_at ?? u.created_at
        u.updated_at = dto.updated_at ?? u.updated_at
        if u.country != dto.country { u.country = dto.country }
        if u.display_name != dto.display_name { u.display_name = dto.display_name }
        if u.email != dto.email { u.email = dto.email }
        if u.phone != dto.phone { u.phone = dto.phone }
        if u.is_team_preferabli != dto.is_team_preferabli { u.is_team_preferabli = dto.is_team_preferabli }
        if u.fname != dto.fname { u.fname = dto.fname }
        if u.lname != dto.lname { u.lname = dto.lname }
        if u.claim_code != dto.claim_code { u.claim_code = dto.claim_code }
        if u.has_merchant_access != dto.has_merchant_access { u.has_merchant_access = dto.has_merchant_access }
        if u.has_kiosks != dto.has_kiosks { u.has_kiosks = dto.has_kiosks }
        if u.zip_code != dto.zip_code { u.zip_code = dto.zip_code }
        if u.intercom_hmac != dto.intercom_hmac { u.intercom_hmac = dto.intercom_hmac }
        if u.rating_collection_id != dto.rating_collection_id { u.rating_collection_id = dto.rating_collection_id }
        if u.provided_feedback_at != dto.provided_feedback_at { u.provided_feedback_at = dto.provided_feedback_at }
        if u.wishlist_collection_id != dto.wishlist_collection_id { u.wishlist_collection_id = dto.wishlist_collection_id }
        if u.avatar_background_color_hex != dto.avatar_background_color_hex { u.avatar_background_color_hex = dto.avatar_background_color_hex }
        if u.avatar_text_color_hex != dto.avatar_text_color_hex { u.avatar_text_color_hex = dto.avatar_text_color_hex }
        if let avatarDTO = dto.avatar {
            try checkCancelled()
            let media = try upsertMedia(from: avatarDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            u.avatar = media
        } else {
            try checkCancelledBeforeRelationshipWrite()
            u.avatar = nil
        }

        return u
    }

    // MARK: - Channel

    @discardableResult
    nonisolated static func upsertChannel(from dto: ChannelDTO, in ctx: ModelContext) throws -> Channel {

        try checkCancelled()

        let c = try fetchOrInsert(Channel.self, id: dto.id, in: ctx) { Channel(id: dto.id) }

        if c.account_id != dto.account_id { c.account_id = dto.account_id }
        if c.name != dto.name { c.name = dto.name }
        if c.description_text != dto.description { c.description_text = dto.description }
        if c.order != dto.order { c.order = dto.order }
        if c.archived != dto.archived { c.archived = dto.archived }
        if c.published != dto.published { c.published = dto.published }
        if c.default_display_vintages != dto.default_display_vintages { c.default_display_vintages = dto.default_display_vintages }
        if c.default_display_variants != dto.default_display_variants { c.default_display_variants = dto.default_display_variants }
        if c.default_display_variant_details != dto.display_variant_details { c.default_display_variant_details = dto.display_variant_details }
        if c.default_display_price != dto.default_display_price { c.default_display_price = dto.default_display_price }
        if c.default_display_quantity != dto.default_display_quantity { c.default_display_quantity = dto.default_display_quantity }
        if c.default_display_bin != dto.default_display_bin { c.default_display_bin = dto.default_display_bin }
        if c.default_downweight_previous_recs_duration != dto.default_downweight_previous_recs_duration { c.default_downweight_previous_recs_duration = dto.default_downweight_previous_recs_duration }
        if c.has_download_pdf != dto.has_download_pdf { c.has_download_pdf = dto.has_download_pdf }
        if c.has_download_csv != dto.has_download_csv { c.has_download_csv = dto.has_download_csv }
        if c.has_download_xlsx != dto.has_download_xlsx { c.has_download_xlsx = dto.has_download_xlsx }
        if c.is_retailer != dto.is_retailer { c.is_retailer = dto.is_retailer }
        if c.is_producer != dto.is_producer { c.is_producer = dto.is_producer }
        if c.is_restaurant != dto.is_restaurant { c.is_restaurant = dto.is_restaurant }
        if c.is_hospitality != dto.is_hospitality { c.is_hospitality = dto.is_hospitality }
        if c.is_event != dto.is_event { c.is_event = dto.is_event }
        if c.is_verified != dto.is_verified { c.is_verified = dto.is_verified }
        if c.default_timezone != dto.default_timezone { c.default_timezone = dto.default_timezone }
        if c.default_currency != dto.default_currency { c.default_currency = dto.default_currency }
        if c.default_badge_method != dto.default_badge_method { c.default_badge_method = dto.default_badge_method }
        if c.num_dollar_signs_cutoff_1 != dto.num_dollar_signs_cutoff_1 { c.num_dollar_signs_cutoff_1 = dto.num_dollar_signs_cutoff_1 }
        if c.num_dollar_signs_cutoff_2 != dto.num_dollar_signs_cutoff_2 { c.num_dollar_signs_cutoff_2 = dto.num_dollar_signs_cutoff_2 }
        if c.num_dollar_signs_cutoff_3 != dto.num_dollar_signs_cutoff_3 { c.num_dollar_signs_cutoff_3 = dto.num_dollar_signs_cutoff_3 }
        if c.num_dollar_signs_cutoff_4 != dto.num_dollar_signs_cutoff_4 { c.num_dollar_signs_cutoff_4 = dto.num_dollar_signs_cutoff_4 }
        if c.num_dollar_signs_cutoff_5 != dto.num_dollar_signs_cutoff_5 { c.num_dollar_signs_cutoff_5 = dto.num_dollar_signs_cutoff_5 }
        if c.currency_exchange_multiplier_from_foreign_to_usd != dto.currency_exchange_multiplier_from_foreign_to_usd { c.currency_exchange_multiplier_from_foreign_to_usd = dto.currency_exchange_multiplier_from_foreign_to_usd }
        if c.featured_collection_id != dto.featured_collection_id { c.featured_collection_id = dto.featured_collection_id }
        if c.primary_inventory_id != dto.primary_inventory_id { c.primary_inventory_id = dto.primary_inventory_id }
        if c.primary_questionnaire_id != dto.primary_questionnaire_id { c.primary_questionnaire_id = dto.primary_questionnaire_id }
        if c.default_curation_batch_id != dto.default_curation_batch_id { c.default_curation_batch_id = dto.default_curation_batch_id }
        if c.default_curation_questions_batch_id != dto.default_curation_questions_batch_id { c.default_curation_questions_batch_id = dto.default_curation_questions_batch_id }
        if c.max_number_of_venues != dto.max_number_of_venues { c.max_number_of_venues = dto.max_number_of_venues }
        c.created_at = dto.created_at ?? c.created_at
        c.updated_at = dto.updated_at ?? c.updated_at
        if let imgDTO = dto.primary_image {
            try checkCancelled()
            let media = try upsertMedia(from: imgDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if c.primary_image !== media { c.primary_image = media }
        }

        if let imgDTOs = dto.images {
            var newImages: [Media] = []
            newImages.reserveCapacity(imgDTOs.count)

            for img in imgDTOs {
                try checkCancelled()
                newImages.append(try upsertMedia(from: img, in: ctx))
            }

            try checkCancelledBeforeRelationshipWrite()
            c.images = newImages
        }

        // Join rows: channel_venues (preserve per-edge flags)
        if let joinDTOs = dto.channel_venues {
            var newJoins: [ChannelVenue] = []
            newJoins.reserveCapacity(joinDTOs.count)

            for j in joinDTOs {
                try checkCancelled()

                let cv = try fetchOrInsert(ChannelVenue.self, id: j.id, in: ctx) { ChannelVenue(id: j.id) }

                if cv.is_primary != j.is_primary { cv.is_primary = j.is_primary }
                if cv.archived != j.archived { cv.archived = j.archived }
                try checkCancelledBeforeRelationshipWrite()
                if cv.channel?.id != c.id { cv.channel = c }

                if let vDTO = j.venue {
                    try checkCancelled()
                    let v = try upsertVenue(from: vDTO, in: ctx)

                    try checkCancelledBeforeRelationshipWrite()
                    if cv.venue?.id != v?.id { cv.venue = v }
                }

                newJoins.append(cv)
            }

            try checkCancelledBeforeRelationshipWrite()
            c.channel_venues = newJoins
        }

        return c
    }

    @discardableResult
    nonisolated static func upsertMarketsSourceOfTruth(
        from rootDTOs: [MarketDTO],
        in ctx: ModelContext
    ) throws -> [Market] {

        try checkCancelled()

        // 1) Collect all market IDs in the incoming forest
        var keepMarketIDs = Set<Int>()
        keepMarketIDs.reserveCapacity(rootDTOs.count * 2)

        func collect(_ dto: MarketDTO) throws {
            try checkCancelled()
            keepMarketIDs.insert(dto.id)
            if let submarkets = dto.submarkets {
                for child in submarkets { try collect(child) }
            }
        }

        for dto in rootDTOs { try collect(dto) }

        // 2) Delete any local Markets not in keep set
        try deleteMarketsNotInSet(keepMarketIDs, in: ctx)

        // 3) Upsert the forest (root parent = nil)
        var roots: [Market] = []
        roots.reserveCapacity(rootDTOs.count)

        for dto in rootDTOs {
            try checkCancelled()
            let m = try upsertMarketTreeNodeSourceOfTruth(from: dto, parent: nil, in: ctx)
            roots.append(m)
        }

        return roots
    }

    nonisolated private static func deleteMarketsNotInSet(
        _ keep: Set<Int>,
        in ctx: ModelContext
    ) throws {

        try checkCancelled()

        let all = try ctx.fetch(FetchDescriptor<Market>())

        for m in all {
            try checkCancelled()
            if !keep.contains(m.id) {
                // Deleting while a logout wipe is happening is also a hot point.
                try checkCancelledBeforeRelationshipWrite()
                ctx.delete(m) // cascades to submarkets + traits because of deleteRule
            }
        }
    }

    @discardableResult
    nonisolated private static func upsertMarketTreeNodeSourceOfTruth(
        from dto: MarketDTO,
        parent: Market?,
        in ctx: ModelContext
    ) throws -> Market {

        try checkCancelled()

        let market = try fetchOrInsert(Market.self, id: dto.id, in: ctx) { Market(id: dto.id) }

        try checkCancelled()

        // Fields
        if market.status != dto.status { market.status = dto.status }
        if market.name != dto.name { market.name = dto.name }
        if market.desc != dto.description { market.desc = dto.description }
        if market.image_url != dto.image_url { market.image_url = dto.image_url }
        if market.order != dto.top_level_order { market.order = dto.top_level_order }
        if market.country_code != dto.country_code { market.country_code = dto.country_code }
        if market.latitude != dto.latitude { market.latitude = dto.latitude }
        if market.longitude != dto.longitude { market.longitude = dto.longitude }
        market.top_level = dto.top_level_order != nil
        if market.display_appellations != dto.display_appellations { market.display_appellations = dto.display_appellations }
        market.created_at = dto.created_at ?? market.created_at
        market.updated_at = dto.updated_at ?? market.updated_at
        if market.default_span_delta != dto.default_span_delta { market.default_span_delta = dto.default_span_delta }
        if market.distance_unit != dto.distance_unit { market.distance_unit = dto.distance_unit }
        if market.currency_code != dto.currency_code {
            market.currency_code = dto.currency_code
        }
        // Parent
        try checkCancelledBeforeRelationshipWrite()
        if market.parent?.id != parent?.id {
            market.parent = parent
        }

        // Traits: source-of-truth per market
        let assocDTOs = dto.market_trait_associations ?? []
        try upsertMarketTraitsSourceOfTruth(from: assocDTOs, for: market, in: ctx)

        // Children
        let childDTOs = dto.submarkets ?? []
        var newChildren: [Market] = []
        newChildren.reserveCapacity(childDTOs.count)

        for childDTO in childDTOs {
            try checkCancelled()
            let child = try upsertMarketTreeNodeSourceOfTruth(from: childDTO, parent: market, in: ctx)
            newChildren.append(child)
        }

        if !sameIDs(market.submarkets, newChildren) {
            try checkCancelledBeforeRelationshipWrite()
            market.submarkets = newChildren
        }

        return market
    }
    
    @discardableResult
    nonisolated private static func upsertMarketTraitAssociationForVenue(
        from dto: MarketTraitDTO,
        venue: Venue,
        market: Market?,
        in ctx: ModelContext
    ) throws -> MarketTrait {

        try checkCancelled()

        // 1) Hydrate trait
        let t = try fetchOrInsert(MarketTrait.self, id: dto.id, in: ctx) { MarketTrait(id: dto.id) }
        if t.type != dto.type { t.type = dto.type }
        if t.name != dto.name { t.name = dto.name }
        if t.icon_url != dto.icon_url { t.icon_url = dto.icon_url }
        t.created_at = dto.created_at ?? t.created_at
        t.updated_at = dto.updated_at ?? t.updated_at
        // 2) Ensure join row exists (order is not provided by this DTO; keep existing)
        let scopeMarketID = market?.id
        let key = VenueMarketTrait.makeKey(venueID: venue.id, marketID: scopeMarketID, traitID: t.id)

        let link: VenueMarketTrait
        if let existing = try Storage.fetchByKey(VenueMarketTrait.self, key: key, in: ctx) {
            link = existing
        } else {
            let created = VenueMarketTrait(key: key, venue: venue, trait: t, market_id: scopeMarketID)
            ctx.insert(created)
            link = created
        }

        // Re-assert denorms (helps after wipes / partial graph)
        link.venue_id = venue.id
        link.trait_id = t.id
        link.market_id = scopeMarketID
        link.isTombstoned = false

        try checkCancelledBeforeRelationshipWrite()
        if link.venue.id != venue.id { link.venue = venue }
        if link.trait.id != t.id { link.trait = t }

        // Ensure venue list contains it (avoid duplicates)
        try checkCancelledBeforeRelationshipWrite()
        if !venue.venue_market_traits.contains(where: { $0.key == link.key }) {
            venue.venue_market_traits.append(link)
        }

        return t
    }

    /// Source of truth:
    /// - Upsert all MarketTraitAssociation rows in DTO
    /// - Delete any local MarketTraitAssociation linked to this market that isn't in DTO
    nonisolated private static func upsertMarketTraitsSourceOfTruth(
        from assocDTOs: [MarketTraitAssociationDTO],
        for market: Market,
        in ctx: ModelContext
    ) throws {

        try checkCancelled()

        let keepAssociationIDs = Set(assocDTOs.map { $0.id })

        // 1) Delete missing associations for this market
        if !market.traits.isEmpty {
            for existing in market.traits {
                try checkCancelled()
                if !keepAssociationIDs.contains(existing.id) {
                    try checkCancelledBeforeRelationshipWrite()
                    ctx.delete(existing)
                }
            }
        }

        // 2) Upsert / build new ordered list (preserve API order)
        var newAssocs: [MarketTraitAssociation] = []
        newAssocs.reserveCapacity(assocDTOs.count)

        for aDTO in assocDTOs {
            try checkCancelled()

            guard let traitDTO = aDTO.market_trait else { continue }

            // Hydrate trait using *traitDTO.id* (NOT association id)
            let mt = try fetchOrInsert(MarketTrait.self, id: traitDTO.id, in: ctx) { MarketTrait(id: traitDTO.id) }
            if mt.type != traitDTO.type { mt.type = traitDTO.type }
            if mt.name != traitDTO.name { mt.name = traitDTO.name }
            if mt.icon_url != traitDTO.icon_url { mt.icon_url = traitDTO.icon_url }
            mt.created_at = traitDTO.created_at ?? mt.created_at
            mt.updated_at = traitDTO.updated_at ?? mt.updated_at
            // Association row uses *aDTO.id*
            let mta = try fetchOrInsert(MarketTraitAssociation.self, id: aDTO.id, in: ctx) {
                MarketTraitAssociation(id: aDTO.id, market: market, market_trait: mt)
            }

            if mta.order != aDTO.order { mta.order = aDTO.order }
            if mta.is_filter_option != aDTO.is_filter_option { mta.is_filter_option = aDTO.is_filter_option }
            mta.created_at = aDTO.created_at ?? mta.created_at
            mta.updated_at = aDTO.updated_at ?? mta.updated_at
            try checkCancelledBeforeRelationshipWrite()
            if mta.market.id != market.id { mta.market = market }
            if mta.market_trait.id != mt.id { mta.market_trait = mt }

            newAssocs.append(mta)
        }

        if !sameTraitIDs(market.traits, newAssocs) {
            try checkCancelledBeforeRelationshipWrite()
            market.traits = newAssocs
        }
    }

        @discardableResult
        nonisolated static func upsertRecipeGroup(from dto: RecipeGroupDTO, in ctx: ModelContext) throws -> RecipeGroup {

            try checkCancelled()

            let g = try fetchOrInsert(RecipeGroup.self, id: dto.id, in: ctx) { RecipeGroup(id: dto.id) }

            g.created_at = dto.created_at ?? g.created_at
            g.updated_at = dto.updated_at ?? g.updated_at
            if g.order != dto.order { g.order = dto.order }
            if g.internal_notes != dto.internal_notes { g.internal_notes = dto.internal_notes }
            if g.name != dto.name { g.name = dto.name }
            if g.type != dto.type { g.type = dto.type }
            if g.icon_svg_url != dto.icon_svg_url { g.icon_svg_url = dto.icon_svg_url }
            // Primary image
            if let imgDTO = dto.primary_image {
                try checkCancelled()
                let media = try upsertMedia(from: imgDTO, in: ctx)

                try checkCancelledBeforeRelationshipWrite()
                if g.primary_image !== media { g.primary_image = media }
            } else {
                try checkCancelledBeforeRelationshipWrite()
                g.primary_image = nil
            }

            return g
        }

        // MARK: - Recipe

        @discardableResult
        nonisolated static func upsertRecipe(from dto: RecipeDTO, in ctx: ModelContext) throws -> Recipe {

            try checkCancelled()

            let fc = try upsertFoodCategory(from: dto.food_category, in: ctx)

            let r = try fetchOrInsert(Recipe.self, id: dto.id, in: ctx) { Recipe(id: dto.id, category: fc) }

            r.created_at = dto.created_at ?? r.created_at
            r.updated_at = dto.updated_at ?? r.updated_at
            if r.merchant_recipe_id != dto.merchant_recipe_id { r.merchant_recipe_id = dto.merchant_recipe_id }
            if r.url != dto.url { r.url = dto.url }
            if r.primary_image_url != dto.primary_image_url { r.primary_image_url = dto.primary_image_url }
            if r.desc != dto.description { r.desc = dto.description }
            if r.name != dto.name { r.name = dto.name }
            if let groupDTOs = dto.recipe_groups {
                var newGroups: [RecipeGroup] = []
                newGroups.reserveCapacity(groupDTOs.count)

                for gDTO in groupDTOs {
                    try checkCancelled()
                    newGroups.append(try upsertRecipeGroup(from: gDTO, in: ctx))
                }

                try checkCancelledBeforeRelationshipWrite()
                r.recipe_groups = newGroups
            }

            return r
        }
    
    @discardableResult
    nonisolated static func upsertProductRecipe(order: Int, recipe: Recipe, product: Product, in ctx: ModelContext) throws -> ProductRecipe {

        try checkCancelled()
        
        let key = ProductRecipe.makeKey(order: order, recipeId: recipe.id, productId: product.id)

        let pr: ProductRecipe
        if let existing = try Storage.fetchByKey(ProductRecipe.self, key: key, in: ctx) {
            pr = existing
        } else {
            let created = ProductRecipe(key: key, order: order, recipe: recipe, product: product)
            ctx.insert(created)
            pr = created
        }

        return pr
    }
    
    @discardableResult
    nonisolated static func upsertCTABucketAssociation(from dto: CTABucketAssociationDTO, page: CTAPage, bucket: CTABucket, in ctx: ModelContext) throws -> CTABucketAssociation {

        try checkCancelled()

        let r = try fetchOrInsert(CTABucketAssociation.self, id: dto.id, in: ctx) { CTABucketAssociation(id: dto.id, page: page, bucket: bucket) }

        if r.status != dto.status { r.status = dto.status }

        r.page = page
        r.bucket = bucket
        r.isTombstoned = false
        r.created_at = dto.created_at ?? r.created_at
        r.updated_at = dto.updated_at ?? r.updated_at
        if r.order != dto.order { r.order = dto.order }
        return r
    }
    
    @discardableResult
    nonisolated static func upsertCTABucket(from dto: CTABucketDTO, in ctx: ModelContext) throws -> CTABucket {

        try checkCancelled()


        let r = try fetchOrInsert(CTABucket.self, id: dto.id, in: ctx) { CTABucket(id: dto.id) }

        r.created_at = dto.created_at ?? r.created_at
        r.updated_at = dto.updated_at ?? r.updated_at
        if r.name != dto.name { r.name = dto.name }
        if r.desc != dto.description { r.desc = dto.description }
        if r.type != dto.type { r.type = dto.type }
        if r.dynamic_market_id != dto.dynamic_market_id { r.dynamic_market_id = dto.dynamic_market_id }
        if r.item_width != dto.item_width { r.item_width = dto.item_width }
        if r.item_height != dto.item_height { r.item_height = dto.item_height }
        if r.item_corner_radius != dto.item_corner_radius { r.item_corner_radius = dto.item_corner_radius }
        if r.deeplink_url != dto.deeplink_url { r.deeplink_url = dto.deeplink_url }
        if let associations = dto.bucket_item_associations {
            // In-progress associations can have no item. Hide any cached version
            // as well, while continuing to import the rest of the bucket.
            let keepIDs = Set(associations.filter { $0.item != nil }.map(\.id))

            for oldAssociation in r.bucket_item_associations where !keepIDs.contains(oldAssociation.id) {
                oldAssociation.isTombstoned = true
            }

            for associationDTO in associations {
                try checkCancelled()
                guard let itemDTO = associationDTO.item else { continue }

                let item = try upsertCTABucketItem(
                    from: itemDTO,
                    in: ctx
                )

                _ = try upsertCTABucketItemAssociation(
                    from: associationDTO,
                    bucket: r,
                    item: item,
                    in: ctx
                )
            }
        }

        return r
    }
    
    @discardableResult
    nonisolated static func upsertCTAPage(from dto: CTAPageDTO, in ctx: ModelContext) throws -> CTAPage {

        try checkCancelled()


        let r = try fetchOrInsert(CTAPage.self, id: dto.id, in: ctx) { CTAPage(id: dto.id) }

        if r.status != dto.status { r.status = dto.status }

        r.created_at = dto.created_at ?? r.created_at
        r.updated_at = dto.updated_at ?? r.updated_at
        if r.name != dto.name { r.name = dto.name }
        if r.slug != dto.slug { r.slug = dto.slug }
        if r.market_id != dto.market_id { r.market_id = dto.market_id }
        if r.affiliate_id != dto.affiliate_id { r.affiliate_id = dto.affiliate_id }
        r.isTombstoned = false

        if let bucketAssociations = dto.page_bucket_associations {
            // The API can retain an association whose bucket is null.
            // Exclude it from the live IDs so any cached association is hidden too.
            let keepIDs = Set(bucketAssociations.filter { $0.bucket != nil }.map(\.id))

            for oldAssociation in r.page_bucket_associations where !keepIDs.contains(oldAssociation.id) {
                oldAssociation.isTombstoned = true
            }

            for association in bucketAssociations {
                try checkCancelled()
                guard let bucketDTO = association.bucket else { continue }
                let bucket = try upsertCTABucket(from: bucketDTO, in: ctx)
                _ = try upsertCTABucketAssociation(
                    from: association,
                    page: r,
                    bucket: bucket,
                    in: ctx
                )
            }
        } else {
            for page_bucket_ass in r.page_bucket_associations {
                page_bucket_ass.isTombstoned = true
            }
        }

        return r
    }
    
    @discardableResult
    nonisolated static func upsertCTABucketItemAssociation(
        from dto: CTABucketItemAssociationDTO,
        bucket: CTABucket,
        item: CTABucketItem,
        in ctx: ModelContext
    ) throws -> CTABucketItemAssociation {

        try checkCancelled()

        let r = try fetchOrInsert(CTABucketItemAssociation.self, id: dto.id, in: ctx) {
            CTABucketItemAssociation(id: dto.id, bucket: bucket, item: item)
        }

        if r.status != dto.status { r.status = dto.status }

        r.bucket = bucket
        r.item = item
        r.isTombstoned = false
        if r.order != dto.order { r.order = dto.order }
        r.created_at = dto.created_at ?? r.created_at
        r.updated_at = dto.updated_at ?? r.updated_at
        return r
    }

        @discardableResult
    nonisolated static func upsertCTABucketItem(
        from dto: CTABucketItemDTO,
        in ctx: ModelContext
    ) throws -> CTABucketItem {
        
        try checkCancelled()

            let b = try fetchOrInsert(CTABucketItem.self, id: dto.id, in: ctx) {
                CTABucketItem(id: dto.id)
            }
        
            try checkCancelled()

            // Fields
            if b.badge_icon != dto.badge_icon { b.badge_icon = dto.badge_icon }
            if b.badge_color_hex_primary != dto.badge_color_hex_primary { b.badge_color_hex_primary = dto.badge_color_hex_primary }
            if b.is_centered != dto.is_centered { b.is_centered = dto.is_centered }
            if b.half_gradient != dto.half_gradient { b.half_gradient = dto.half_gradient }
            if b.badge_placement != dto.badge_placement { b.badge_placement = dto.badge_placement }
            if b.badge_color_hex_secondary != dto.badge_color_hex_secondary { b.badge_color_hex_secondary = dto.badge_color_hex_secondary }
            if b.badge_text_color_hex != dto.badge_text_color_hex { b.badge_text_color_hex = dto.badge_text_color_hex }
            if b.badge_gradient_css != dto.badge_gradient_css { b.badge_gradient_css = dto.badge_gradient_css }
            if b.text_color_hex != dto.text_color_hex { b.text_color_hex = dto.text_color_hex }
            if b.color_hex_secondary != dto.color_hex_secondary { b.color_hex_secondary = dto.color_hex_secondary }
            if b.color_hex_primary != dto.color_hex_primary { b.color_hex_primary = dto.color_hex_primary }
            if b.gradient_css != dto.gradient_css { b.gradient_css = dto.gradient_css }
            if b.deeplink_url != dto.deeplink_url { b.deeplink_url = dto.deeplink_url }
            if b.badge_title != dto.badge_title { b.badge_title = dto.badge_title }
            if b.title != dto.title { b.title = dto.title }
            if b.desc != dto.description { b.desc = dto.description }
            if b.subtext != dto.subtext { b.subtext = dto.subtext }
            let itinerary = try dto.itinerary.map { itineraryDTO in
                let market = try fetchById(Market.self, id: itineraryDTO.market_id, in: ctx)
                return try upsertItinerary(from: itineraryDTO, market: market, in: ctx)
            }
            let content = try dto.content.map { try upsertContent(from: $0, in: ctx) }
            try checkCancelledBeforeRelationshipWrite()
            if b.itinerary !== itinerary { b.itinerary = itinerary }
            if b.content !== content { b.content = content }
            b.created_at = dto.created_at ?? b.created_at
            b.updated_at = dto.updated_at ?? b.updated_at
            // Primary image
            if let imgDTO = dto.primary_image {
                try checkCancelled()
                let media = try upsertMedia(from: imgDTO, in: ctx)

                try checkCancelledBeforeRelationshipWrite()
                if b.primary_image !== media { b.primary_image = media }
            } else {
                try checkCancelledBeforeRelationshipWrite()
                b.primary_image = nil
            }
        
            return b
        }

        /// Source-of-truth upsert for CTABuckets with scoped deletes.
        ///
        /// - If `scopeMarketId` and `scopeSection` are nil => delete *all* CTAs not in API response.
        /// - If either is set => delete only CTAs matching that scope that are not in API response.
        ///
        /// Returns the IDs that exist after the operation (the keep set).
    @discardableResult
    nonisolated static func upsertCTAPagesSourceOfTruth(
        from responseDTOs: [CTAPageDTO],
        in ctx: ModelContext
    ) throws -> [Int] {
        try checkCancelled()

        for pageDTO in responseDTOs {
            try checkCancelled()

            _ = try upsertCTAPage(
                from: pageDTO,
                in: ctx
            )
        }

        try finalizeItineraryRelationships(in: ctx)

        let keepIDs = Set(responseDTOs.map { $0.id })

        // 3) Then delete old rows
        try deleteCTAPagesNotInSet(
            keepIDs,
            in: ctx
        )

        return Array(keepIDs)
    }

        nonisolated private static func deleteCTAPagesNotInSet(
            _ keep: Set<Int>,
            in ctx: ModelContext
        ) throws {

            try checkCancelled()

            // Build fetch descriptor based on scope
            let fd: FetchDescriptor<CTAPage> = FetchDescriptor<CTAPage>() // global

            let existing = try ctx.fetch(fd)

            // Embedded pages need not appear in the standalone CTA endpoint.
            let itineraryAssociations = try ctx.fetch(FetchDescriptor<ItineraryItemAssociation>(
                predicate: #Predicate { !$0.isTombstoned && $0.cta_page_id != nil }
            ))
            let embeddedPageIDs = Set(itineraryAssociations.compactMap(\.cta_page_id))

            for b in existing {
                try checkCancelled()
                if !keep.contains(b.id) && !embeddedPageIDs.contains(b.id) {
                    try checkCancelledBeforeRelationshipWrite()
                    b.isTombstoned = true
                }
            }
        }

    nonisolated private static func sameTraitIDs(_ a: [MarketTraitAssociation], _ b: [MarketTraitAssociation]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) where x.id != y.id { return false }
        return true
    }
    
    
    nonisolated private static func sameIDs(_ a: [Market], _ b: [Market]) -> Bool {
        guard a.count == b.count else { return false }
        for (x, y) in zip(a, b) where x.id != y.id { return false }
        return true
    }
    
}

extension Storage {

    public nonisolated static func saveCellarCollectionIDs(_ cellarIds: [Int]) {
        let set = Set(cellarIds)
        CellarIDCacheStore.shared.set(set)

        Storage.getKeyStore().set(Array(set), forKey: cellarIDsKey)
    }

    public nonisolated static func loadCellarCollectionIDSetCached() -> Set<Int> {
        if !CellarIDCacheStore.shared.isEmpty() {
            return CellarIDCacheStore.shared.get()
        }

        let arr = Storage.getKeyStore().array(forKey: cellarIDsKey) as? [Int] ?? []
        let set = Set(arr)
        CellarIDCacheStore.shared.set(set)
        return set
    }

    public nonisolated static func isCellarCollectionID(_ id: Int) -> Bool {
        if CellarIDCacheStore.shared.contains(id) { return true }
        return loadCellarCollectionIDSetCached().contains(id)
    }
}

private let cellarIDsKey = "cellar_collection_ids_v1"

private final class CellarIDCacheStore: @unchecked Sendable {
    static let shared = CellarIDCacheStore()

    private var set: Set<Int> = []
    private let lock = NSLock()

    func get() -> Set<Int> {
        lock.lock(); defer { lock.unlock() }
        return set
    }

    func set(_ new: Set<Int>) {
        lock.lock(); defer { lock.unlock() }
        set = new
    }

    func contains(_ id: Int) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return set.contains(id)
    }

    func isEmpty() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return set.isEmpty
    }
}

extension Storage {
    nonisolated final class VenueUpsertBatch: @unchecked Sendable {
        var venuesByID: [Int: Venue]
        var mediaByID: [Int: Media]
        var venueHoursByID: [Int: VenueHour]
        var deliveryMethodsByID: [Int: DeliveryMethod]
        var marketTraitsByID: [Int: MarketTrait]
        var venueMarketTraitsByKey: [String: VenueMarketTrait]
        var venueImagesByKey: [String: VenueImage]

        init(
            venueDTOs: [VenueDTO],
            market: Market?,
            in ctx: ModelContext
        ) throws {
            try Storage.checkCancelled()

            var venueIDs = Set<Int>()
            var mediaIDs = Set<Int>()
            var hourIDs = Set<Int>()
            var deliveryMethodIDs = Set<Int>()
            var marketTraitIDs = Set<Int>()
            var venueMarketTraitKeys = Set<String>()
            var venueImageKeys = Set<String>()

            let scopeMarketID = market?.id

            for dto in venueDTOs {
                venueIDs.insert(dto.id)

                if let id = dto.video?.id { mediaIDs.insert(id) }
                if let id = dto.video_poster?.id { mediaIDs.insert(id) }
                if let id = dto.logo?.id { mediaIDs.insert(id) }
                if let id = dto.primary_image?.id { mediaIDs.insert(id) }

                for image in dto.images ?? [] {
                    mediaIDs.insert(image.id)
                    venueImageKeys.insert(
                        VenueImage.makeKey(venueID: dto.id, mediaID: image.id)
                    )
                }

                for hour in dto.hours ?? [] {
                    hourIDs.insert(hour.id)
                }

                for method in dto.active_delivery_methods ?? [] {
                    deliveryMethodIDs.insert(method.id)
                }

                for row in dto.market_trait_associations ?? [] {
                    guard let trait = row.market_trait else { continue }

                    marketTraitIDs.insert(trait.id)

                    let key = VenueMarketTrait.makeKey(
                        venueID: dto.id,
                        marketID: scopeMarketID,
                        traitID: trait.id
                    )

                    venueMarketTraitKeys.insert(key)
                }
            }

            self.venuesByID = try Storage.fetchExistingVenues(
                ids: Array(venueIDs),
                in: ctx
            )

            self.mediaByID = try Storage.fetchExistingMedia(
                ids: Array(mediaIDs),
                in: ctx
            )

            self.venueHoursByID = try Storage.fetchExistingVenueHours(
                ids: Array(hourIDs),
                in: ctx
            )

            self.deliveryMethodsByID = try Storage.fetchExistingDeliveryMethods(
                ids: Array(deliveryMethodIDs),
                in: ctx
            )

            self.marketTraitsByID = try Storage.fetchExistingMarketTraits(
                ids: Array(marketTraitIDs),
                in: ctx
            )

            self.venueMarketTraitsByKey = try Storage.fetchExistingVenueMarketTraits(
                keys: Array(venueMarketTraitKeys),
                in: ctx
            )

            self.venueImagesByKey = try Storage.fetchExistingVenueImages(
                keys: Array(venueImageKeys),
                in: ctx
            )
        }
    }

    nonisolated static func fetchExistingVenueImages(
        keys: [String],
        in ctx: ModelContext
    ) throws -> [String: VenueImage] {
        let keys = Array(Set(keys))
        guard !keys.isEmpty else { return [:] }

        var result: [String: VenueImage] = [:]
        result.reserveCapacity(keys.count)

        let chunkSize = 500

        for start in stride(from: 0, to: keys.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, keys.count)
            let chunk = Array(keys[start..<end])
            let fd = FetchDescriptor<VenueImage>(
                predicate: #Predicate<VenueImage> { link in
                    chunk.contains(link.key)
                }
            )

            for link in try ctx.fetch(fd) {
                result[link.key] = link
            }
        }

        return result
    }

    nonisolated static func fetchExistingVenueMarketTraits(
        keys: [String],
        in ctx: ModelContext
    ) throws -> [String: VenueMarketTrait] {
        let keys = Array(Set(keys))
        guard !keys.isEmpty else { return [:] }

        var result: [String: VenueMarketTrait] = [:]
        result.reserveCapacity(keys.count)

        let chunkSize = 500

        for start in stride(from: 0, to: keys.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, keys.count)
            let chunk = Array(keys[start..<end])

            let fd = FetchDescriptor<VenueMarketTrait>(
                predicate: #Predicate<VenueMarketTrait> { link in
                    chunk.contains(link.key)
                }
            )

            let links = try ctx.fetch(fd)

            for link in links {
                result[link.key] = link
            }
        }

        return result
    }
    
    @discardableResult
    nonisolated static func cachedVenue(
        id: Int,
        name: String,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> Venue {
        if let existing = batch.venuesByID[id] {
            return existing
        }

        let created = Venue(id: id, name: name)
        created.id = id
        ctx.insert(created)
        batch.venuesByID[id] = created
        return created
    }

    @discardableResult
    nonisolated static func cachedMedia(
        from dto: MediaDTO,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> Media {
        let media: Media

        if let existing = batch.mediaByID[dto.id] {
            media = existing
        } else {
            let created = Media(id: dto.id)
            if created.id != dto.id { created.id = dto.id }
            ctx.insert(created)
            batch.mediaByID[dto.id] = created
            media = created
        }

        if media.path != dto.path { media.path = dto.path }
        if media.type != dto.type { media.type = dto.type }
        if media.mime_type != dto.mime_type { media.mime_type = dto.mime_type }

        if let posterDTO = dto.poster {
            guard posterDTO.id != dto.id else {
                media.poster = nil
                return media
            }

            let poster = try cachedInternalMedia(from: posterDTO, batch: batch, in: ctx)
            media.poster = poster
        } else {
            media.poster = nil
        }

        return media
    }

    @discardableResult
    nonisolated static func cachedInternalMedia(
        from dto: InternalMediaDTO,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> Media {
        let media: Media

        if let existing = batch.mediaByID[dto.id] {
            media = existing
        } else {
            let created = Media(id: dto.id)
            if created.id != dto.id { created.id = dto.id }
            ctx.insert(created)
            batch.mediaByID[dto.id] = created
            media = created
        }

        if media.path != dto.path { media.path = dto.path }
        if media.type != dto.type { media.type = dto.type }
        if media.mime_type != dto.mime_type { media.mime_type = dto.mime_type }

        return media
    }

    @discardableResult
    nonisolated static func cachedVenueHour(
        from dto: VenueHourDTO,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> VenueHour {
        let hour: VenueHour

        if let existing = batch.venueHoursByID[dto.id] {
            hour = existing
        } else {
            let created = VenueHour(id: dto.id)
            if created.id != dto.id { created.id = dto.id }
            ctx.insert(created)
            batch.venueHoursByID[dto.id] = created
            hour = created
        }

        if hour.weekday != dto.weekday { hour.weekday = dto.weekday }
        if hour.open_time != dto.open_time { hour.open_time = dto.open_time }
        if hour.close_time != dto.close_time { hour.close_time = dto.close_time }
        if hour.is_closed != dto.is_closed { hour.is_closed = dto.is_closed }

        return hour
    }

    @discardableResult
    nonisolated static func cachedDeliveryMethod(
        from dto: DeliveryMethodDTO,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> DeliveryMethod {
        let method: DeliveryMethod

        if let existing = batch.deliveryMethodsByID[dto.id] {
            method = existing
        } else {
            let created = DeliveryMethod(id: dto.id)
            if created.id != dto.id { created.id = dto.id }
            ctx.insert(created)
            batch.deliveryMethodsByID[dto.id] = created
            method = created
        }

        if method.shipping_type != dto.shipping_type { method.shipping_type = dto.shipping_type }
        if method.state_abbreviation != dto.state_abbreviation { method.state_abbreviation = dto.state_abbreviation }
        if method.state_display_name != dto.state_display_name { method.state_display_name = dto.state_display_name }
        if method.country != dto.country { method.country = dto.country }
        if method.shipping_cost_note != dto.shipping_cost_note { method.shipping_cost_note = dto.shipping_cost_note }
        if method.shipping_speed_note != dto.shipping_speed_note { method.shipping_speed_note = dto.shipping_speed_note }

        return method
    }

    @discardableResult
    nonisolated static func cachedMarketTrait(
        from dto: MarketTraitDTO,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> MarketTrait {
        let trait: MarketTrait

        if let existing = batch.marketTraitsByID[dto.id] {
            trait = existing
        } else {
            let created = MarketTrait(id: dto.id)
            if created.id != dto.id { created.id = dto.id }
            ctx.insert(created)
            batch.marketTraitsByID[dto.id] = created
            trait = created
        }

        if trait.type != dto.type { trait.type = dto.type }
        if trait.name != dto.name { trait.name = dto.name }
        if trait.icon_url != dto.icon_url { trait.icon_url = dto.icon_url }
        if trait.created_at != dto.created_at { trait.created_at = dto.created_at ?? Date.now }
        if trait.updated_at != dto.updated_at { trait.updated_at = dto.updated_at ?? Date.now }

        return trait
    }

    @discardableResult
    nonisolated static func cachedVenueImage(
        key: String,
        order: Int,
        venue: Venue,
        media: Media,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> VenueImage {
        let link: VenueImage

        if let existing = batch.venueImagesByKey[key] {
            link = existing
        } else {
            let created = VenueImage(
                key: key,
                order: order,
                venue: venue,
                media: media
            )
            ctx.insert(created)
            batch.venueImagesByKey[key] = created
            link = created
        }

        if link.key != key { link.key = key }
        if link.order != order { link.order = order }
        if link.venue_id != venue.id { link.venue_id = venue.id }
        if link.media_id != media.id { link.media_id = media.id }
        if link.isTombstoned { link.isTombstoned = false }

        try checkCancelledBeforeRelationshipWrite()
        if link.venue.id != venue.id { link.venue = venue }
        if link.media.id != media.id { link.media = media }

        return link
    }

    @discardableResult
    nonisolated static func cachedVenueMarketTrait(
        key: String,
        venue: Venue,
        trait: MarketTrait,
        marketID: Int?,
        batch: VenueUpsertBatch,
        in ctx: ModelContext
    ) throws -> VenueMarketTrait {
        let link: VenueMarketTrait

        if let existing = batch.venueMarketTraitsByKey[key] {
            link = existing
        } else {
            let created = VenueMarketTrait(
                key: key,
                venue: venue,
                trait: trait,
                market_id: marketID
            )

            ctx.insert(created)
            batch.venueMarketTraitsByKey[key] = created
            link = created
        }

        if link.key != key {
            link.key = key
        }

        if link.venue_id != venue.id {
            link.venue_id = venue.id
        }

        if link.trait_id != trait.id {
            link.trait_id = trait.id
        }

        if link.market_id != marketID {
            link.market_id = marketID
        }

        if link.isTombstoned {
            link.isTombstoned = false
        }

        try checkCancelledBeforeRelationshipWrite()

        if link.venue.id != venue.id {
            link.venue = venue
        }

        if link.trait.id != trait.id {
            link.trait = trait
        }

        if !venue.venue_market_traits.contains(where: { $0.key == link.key }) {
            venue.venue_market_traits.append(link)
        }

        return link
    }

    @inline(__always)
    nonisolated private static func sameIntIDs<T: HasIntID>(_ lhs: [T], _ rhs: [T]) -> Bool {
        guard lhs.count == rhs.count else { return false }

        for (a, b) in zip(lhs, rhs) {
            if a.id != b.id { return false }
        }

        return true
    }
}

extension Storage {
    nonisolated static func fetchExistingVenues(
        ids: [Int],
        in ctx: ModelContext
    ) throws -> [Int: Venue] {
        let ids = Array(Set(ids))
        guard !ids.isEmpty else { return [:] }

        var result: [Int: Venue] = [:]
        result.reserveCapacity(ids.count)

        let chunkSize = 500

        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, ids.count)
            let chunk = Array(ids[start..<end])

            let fd = FetchDescriptor<Venue>(
                predicate: #Predicate<Venue> { venue in
                    chunk.contains(venue.id)
                }
            )

            for venue in try ctx.fetch(fd) {
                result[venue.id] = venue
            }
        }

        return result
    }

    nonisolated static func fetchExistingMedia(
        ids: [Int],
        in ctx: ModelContext
    ) throws -> [Int: Media] {
        let ids = Array(Set(ids))
        guard !ids.isEmpty else { return [:] }

        var result: [Int: Media] = [:]
        result.reserveCapacity(ids.count)

        let chunkSize = 500

        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, ids.count)
            let chunk = Array(ids[start..<end])

            let fd = FetchDescriptor<Media>(
                predicate: #Predicate<Media> { media in
                    chunk.contains(media.id)
                }
            )

            for media in try ctx.fetch(fd) {
                result[media.id] = media
            }
        }

        return result
    }

    nonisolated static func fetchExistingVenueHours(
        ids: [Int],
        in ctx: ModelContext
    ) throws -> [Int: VenueHour] {
        let ids = Array(Set(ids))
        guard !ids.isEmpty else { return [:] }

        var result: [Int: VenueHour] = [:]
        result.reserveCapacity(ids.count)

        let chunkSize = 500

        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, ids.count)
            let chunk = Array(ids[start..<end])

            let fd = FetchDescriptor<VenueHour>(
                predicate: #Predicate<VenueHour> { hour in
                    chunk.contains(hour.id)
                }
            )

            for hour in try ctx.fetch(fd) {
                result[hour.id] = hour
            }
        }

        return result
    }

    nonisolated static func fetchExistingDeliveryMethods(
        ids: [Int],
        in ctx: ModelContext
    ) throws -> [Int: DeliveryMethod] {
        let ids = Array(Set(ids))
        guard !ids.isEmpty else { return [:] }

        var result: [Int: DeliveryMethod] = [:]
        result.reserveCapacity(ids.count)

        let chunkSize = 500

        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, ids.count)
            let chunk = Array(ids[start..<end])

            let fd = FetchDescriptor<DeliveryMethod>(
                predicate: #Predicate<DeliveryMethod> { method in
                    chunk.contains(method.id)
                }
            )

            for method in try ctx.fetch(fd) {
                result[method.id] = method
            }
        }

        return result
    }

    nonisolated static func fetchExistingMarketTraits(
        ids: [Int],
        in ctx: ModelContext
    ) throws -> [Int: MarketTrait] {
        let ids = Array(Set(ids))
        guard !ids.isEmpty else { return [:] }

        var result: [Int: MarketTrait] = [:]
        result.reserveCapacity(ids.count)

        let chunkSize = 500

        for start in stride(from: 0, to: ids.count, by: chunkSize) {
            try checkCancelled()

            let end = min(start + chunkSize, ids.count)
            let chunk = Array(ids[start..<end])

            let fd = FetchDescriptor<MarketTrait>(
                predicate: #Predicate<MarketTrait> { trait in
                    chunk.contains(trait.id)
                }
            )

            for trait in try ctx.fetch(fd) {
                result[trait.id] = trait
            }
        }

        return result
    }
}

extension Storage {
    nonisolated static func tombstoneExperiencesNotInSet(
        _ keep: Set<Int>,
        rootMarket: Market? = nil,
        scopeVenueId: Int? = nil,
        in ctx: ModelContext
    ) throws {
        try checkCancelled()

        let hierarchyIDs = rootMarket.map { collectMarketHierarchyIDs(from: $0) }

        let fd: FetchDescriptor<Experience>

        if let venueId = scopeVenueId {
            fd = FetchDescriptor(
                predicate: #Predicate<Experience> { experience in
                    experience.venue.id == venueId && !experience.isUnlocked
                }
            )
        } else {
            fd = FetchDescriptor(
                predicate: #Predicate<Experience> { experience in
                    !experience.isUnlocked
                }
            )
        }

        let existing = try ctx.fetch(fd)

        for experience in existing {
            try checkCancelled()

            if keep.contains(experience.id) {
                if experience.isTombstoned {
                    try checkCancelledBeforeRelationshipWrite()
                    experience.isTombstoned = false
                }
                continue
            }

            if let hierarchyIDs {
                let venueMarketIDs = Set(experience.venue.market_ids_cache)

                // Safer: don't tombstone legacy/unknown venue scope.
                if venueMarketIDs.isEmpty {
                    continue
                }

                let isInThisHierarchy = !venueMarketIDs.isDisjoint(with: hierarchyIDs)

                guard isInThisHierarchy else {
                    continue
                }
            }

            try checkCancelledBeforeRelationshipWrite()
            experience.isTombstoned = true
        }
    }
}

// MARK: - GenAI

extension Storage {

    @discardableResult
    nonisolated static func upsertGenAIMessage(
        from dto: GenAIMessageDTO,
        fallbackSessionId: String? = nil,
        fallbackTurn: Int? = nil,
        in ctx: ModelContext
    ) throws -> GenAIMessage {
        try checkCancelled()

        let messageId = dto.id
        let message: GenAIMessage

        let descriptor = FetchDescriptor<GenAIMessage>(
            predicate: #Predicate<GenAIMessage> { $0.id == messageId }
        )

        if let existing = try ctx.fetch(descriptor).first {
            message = existing
        } else if let matchingLocal = try fetchMatchingLocalGenAIMessage(for: dto, in: ctx) {
            message = matchingLocal
            message.id = messageId
        } else {
            message = GenAIMessage(id: messageId)
            ctx.insert(message)
        }

        message.localSendState = nil
        message.sessionId = dto.sessionId ?? fallbackSessionId ?? message.sessionId
        if message.transactionId != dto.transactionId { message.transactionId = dto.transactionId }
        if message.source != dto.source { message.source = dto.source }
        if message.utterance != dto.utterance { message.utterance = dto.utterance }
        message.turn = dto.turn ?? fallbackTurn ?? message.turn
        message.created_at = dto.createdAt ?? message.created_at
        message.updated_at = dto.updatedAt ?? message.updated_at
        if message.userAction != dto.userAction { message.userAction = dto.userAction }
        if message.userOptions != dto.userOptions { message.userOptions = dto.userOptions }
        if message.userSelection != dto.userSelection { message.userSelection = dto.userSelection }
        if message.reportedIssue != dto.reportedIssue { message.reportedIssue = dto.reportedIssue }
        if message.feedbackId != dto.feedbackId { message.feedbackId = dto.feedbackId }
        message.positiveReaction = dto.positiveReaction ?? message.positiveReaction
        message.isTombstoned = isGenAISelectionActionOnlyMessage(dto)

        if message.variantIds != dto.variantIds { message.variantIds = dto.variantIds }
        if message.foodIds != dto.foodIds { message.foodIds = dto.foodIds }
        // Product IDs are finalized after hydration. Keep any direct entity IDs now.
        if message.productIds != dto.productEntityIds { message.productIds = dto.productEntityIds }
        if !dto.utteranceObjects.isEmpty {
            try replaceGenAIUtteranceObjects(on: message, with: dto.utteranceObjects, in: ctx)
        }

        try applyGenAISelectionActionIfNeeded(from: dto, in: ctx)

        return message
    }
    
    private nonisolated static func isGenAISelectionActionOnlyMessage(
        _ dto: GenAIMessageDTO
    ) -> Bool {
        guard dto.utterance?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true,
              let action = dto.userAction
        else { return false }

        return [
            "btn_confirm",
            "btn_reject",
            "btn_recipe_entity_confirm",
            "btn_recipe_entity_reject",
            "btn_food_entity_confirm",
            "btn_wine_entity_confirm",
            "btn_food_entity_reject",
            "btn_wine_entity_reject"
        ].contains(action)
    }
    
    private struct GenAIParsedSelection {
        let entityId: Int?
        var entityType: String? = nil
    }

    private nonisolated static func applyGenAISelectionActionIfNeeded(
        from dto: GenAIMessageDTO,
        in ctx: ModelContext
    ) throws {
        guard let sessionId = dto.sessionId,
              let turn = dto.turn,
              let action = dto.userAction
        else { return }

        let isFoodConfirm = ["btn_food_entity_confirm", "btn_recipe_entity_confirm"].contains(action)
        let isProductConfirm = action == "btn_wine_entity_confirm"
        let isFoodReject = ["btn_food_entity_reject", "btn_recipe_entity_reject"].contains(action)
        let isProductReject = action == "btn_wine_entity_reject"

        guard action == "btn_confirm" || action == "btn_reject" ||
              isFoodConfirm || isProductConfirm || isFoodReject || isProductReject else { return }
        let selection = parseGenAIUserSelection(dto.userSelection)

        let descriptor = FetchDescriptor<GenAIMessage>(
            predicate: #Predicate<GenAIMessage> { message in
                message.sessionId == sessionId &&
                message.turn < turn &&
                message.isTombstoned == false
            },
            sortBy: [SortDescriptor(\.turn, order: .reverse)]
        )

        let previousMessages = try ctx.fetch(descriptor)

        guard let target = previousMessages.first(where: { message in
            if action == "btn_confirm" || action == "btn_reject" {
                guard message.isUserSelection else { return false }
                switch selection.entityType {
                case "recipe_name": return message.hasRecipeOptions
                case "food_name": return message.hasFoodOptions
                case "product_name", "wine_name": return message.hasProductOptions
                default: return message.hasSelectionOptions
                }
            } else if isFoodConfirm || isFoodReject {
                return action.contains("recipe") ? message.hasRecipeOptions : message.hasFoodOptions
            } else {
                return message.hasProductOptions
            }
        }) else { return }

        if action == "btn_confirm" {
            let isProduct = selection.entityType.map { ["product_name", "wine_name"].contains($0) }
                ?? target.hasProductOptions
            if isProduct {
                target.selectedProductId = selection.entityId
            } else {
                target.selectedFoodId = selection.entityId
            }
            target.didRejectSelection = false
            target.updated_at = Date()
        } else if isFoodConfirm {
            target.selectedFoodId = selection.entityId
            target.didRejectSelection = false
            target.updated_at = Date()
        } else if isProductConfirm {
            let selection = parseGenAIUserSelection(dto.userSelection)
            target.selectedProductId = selection.entityId
            target.didRejectSelection = false
            target.updated_at = Date()
        } else {
            target.didRejectSelection = true
            target.updated_at = Date()
        }
    }
    
    private nonisolated static func parseGenAIUserSelection(
        _ raw: String?
    ) -> GenAIParsedSelection {
        guard var raw else {
            return GenAIParsedSelection(entityId: nil)
        }

        raw = raw.replacingOccurrences(of: "=>", with: ":")

        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return GenAIParsedSelection(entityId: nil)
        }

        return GenAIParsedSelection(
            entityId: object["entity_id"] as? Int,
            entityType: object["entity_type"] as? String
        )
    }


    private nonisolated static func fetchMatchingLocalGenAIMessage(
        for dto: GenAIMessageDTO,
        in ctx: ModelContext
    ) throws -> GenAIMessage? {
        guard let sessionId = dto.sessionId,
              let turn = dto.turn
        else { return nil }

        let descriptor = FetchDescriptor<GenAIMessage>(
            predicate: #Predicate<GenAIMessage> { message in
                message.sessionId == sessionId &&
                message.turn == turn &&
                message.isTombstoned == false
            }
        )

        let candidates = try ctx.fetch(descriptor)
        return candidates.first { candidate in
            if let source = dto.source, candidate.source != source { return false }

            if let utterance = dto.utterance,
               let candidateUtterance = candidate.utterance,
               candidateUtterance != utterance {
                return false
            }

            return true
        }
    }

    nonisolated static func updateGenAIMessageProductIds(
        messageId: Int,
        productIds: [Int],
        in ctx: ModelContext
    ) throws {
        guard let message = try fetchGenAIMessage(id: messageId, in: ctx) else { return }
        message.productIds = productIds.uniqued()
        message.updated_at = Date()
    }

    nonisolated static func fetchGenAIMessage(id: Int, in ctx: ModelContext) throws -> GenAIMessage? {
        let descriptor = FetchDescriptor<GenAIMessage>(
            predicate: #Predicate<GenAIMessage> { $0.id == id }
        )
        return try ctx.fetch(descriptor).first
    }

    private nonisolated static func replaceGenAIUtteranceObjects(
        on message: GenAIMessage,
        with utteranceDTOs: [GenAIUtteranceDTO],
        in ctx: ModelContext
    ) throws {
        for utterance in message.utteranceObjects {
            ctx.delete(utterance)
        }
        message.utteranceObjects.removeAll()

        for (utteranceIndex, utteranceDTO) in utteranceDTOs.enumerated() {
            try checkCancelled()

            let utterance = GenAIUtterance(
                type: utteranceDTO.type ?? "",
                subType: utteranceDTO.subType ?? "",
                order: utteranceDTO.order ?? utteranceIndex
            )
            utterance.message = message
            ctx.insert(utterance)

            for (contentIndex, contentDTO) in utteranceDTO.content.enumerated() {
                let content = GenAIUtteranceContent(
                    remoteId: contentDTO.remoteId,
                    productId: contentDTO.productId,
                    entityId: contentDTO.entityId,
                    order: contentDTO.order ?? contentIndex,
                    entityName: contentDTO.entityName,
                    entityProbability: contentDTO.entityProbability,
                    name: contentDTO.name,
                    recognitionType: contentDTO.recognitionType,
                    displayData: contentDTO.displayData
                )
                content.utterance = utterance
                ctx.insert(content)
                utterance.content.append(content)
            }

            message.utteranceObjects.append(utterance)
        }
    }
}

extension Storage {

    // MARK: - Content

    @discardableResult
    nonisolated static func upsertContent(
        from dto: ContentDTO,
        parent: ContentItem? = nil,
        includeChildren: Bool = true,
        includePersonalityAssociations: Bool = true,
        in ctx: ModelContext
    ) throws -> ContentItem {

        try checkCancelled()

        let content = try fetchOrInsert(ContentItem.self, id: dto.id, in: ctx) {
            ContentItem(id: dto.id)
        }

        content.created_at = dto.created_at ?? content.created_at
        content.updated_at = dto.updated_at ?? content.updated_at
        if content.title != dto.title { content.title = dto.title }
        if content.desc != dto.description { content.desc = dto.description }
        if content.episode_name != dto.episode_name { content.episode_name = dto.episode_name }
        if content.episode_order != dto.episode_order { content.episode_order = dto.episode_order }
        // Parent. If this method is being called while walking a parent's child list,
        // prefer the supplied parent to avoid recursive parent/child loops.
        if let parent {
            try checkCancelledBeforeRelationshipWrite()
            if content.content_parent?.id != parent.id {
                content.content_parent = parent
            }
        } else if let parentDTO = dto.content_parent {
            let resolvedParent = try upsertContent(
                from: parentDTO,
                parent: nil,
                includeChildren: false,
                includePersonalityAssociations: false,
                in: ctx
            )

            try checkCancelledBeforeRelationshipWrite()
            if content.content_parent?.id != resolvedParent.id {
                content.content_parent = resolvedParent
            }
        } else {
            try checkCancelledBeforeRelationshipWrite()
            if content.content_parent != nil {
                content.content_parent = nil
            }
        }

        // Primary media: content endpoint is authoritative; nil clears.
        if let mediaDTO = dto.primary_media {
            try checkCancelled()
            let media = try upsertMedia(from: mediaDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if content.primary_media !== media {
                content.primary_media = media
            }
        } else {
            try checkCancelledBeforeRelationshipWrite()
            if content.primary_media != nil {
                content.primary_media = nil
            }
        }

        // Product cache is authoritative for the product/variant objects referenced by
        // variant_associations. Associations now carry product_id + variant_id only.
        if let productDTOs = dto.products_cache {
            for productDTO in productDTOs {
                try checkCancelled()
                _ = try upsertProduct(from: productDTO, in: ctx)
            }
        }

        // Venue cache is authoritative for Venue objects referenced by venue_associations.
        // Save every cached venue regardless of whether it is associated with this content item.
        if let venueDTOs = dto.venues_cache {
            for venueDTO in venueDTOs {
                try checkCancelled()
                _ = try upsertVenue(from: venueDTO, in: ctx)
            }
        }

//        if includeChildren, let childDTOs = dto.content_children {
//            var newChildren: [ContentItem] = []
//            newChildren.reserveCapacity(childDTOs.count)
//
//            for childDTO in childDTOs {
//                try checkCancelled()
//                let child = try upsertContent(
//                    from: childDTO,
//                    parent: content,
//                    includeChildren: true,
//                    includePersonalityAssociations: includePersonalityAssociations,
//                    in: ctx
//                )
//                newChildren.append(child)
//            }
//
//            if !sameIntIDs(content.content_children, newChildren) {
//                try checkCancelledBeforeRelationshipWrite()
//                content.content_children = newChildren
//            }
//        }

        if includePersonalityAssociations,
           let associationDTOs = dto.personality_associations {
            var newAssociations: [ContentPersonalityAssociation] = []
            newAssociations.reserveCapacity(associationDTOs.count)

            for associationDTO in associationDTOs {
                try checkCancelled()
                guard let personalityDTO = associationDTO.personality else { continue }

                let personality = try upsertPersonality(
                    from: personalityDTO,
                    in: ctx
                )

                let association = try upsertContentPersonalityAssociation(
                    from: associationDTO,
                    content: content,
                    personality: personality,
                    in: ctx
                )

                newAssociations.append(association)
            }

            try deleteMissing(content.personality_associations, keeping: Set(newAssociations.map(\.id)), in: ctx)

            if !sameIntIDs(content.personality_associations, newAssociations) {
                try checkCancelledBeforeRelationshipWrite()
                content.personality_associations = newAssociations
            }
        }

        if let associationDTOs = dto.variant_associations {
            var newAssociations: [ContentVariantAssociation] = []
            newAssociations.reserveCapacity(associationDTOs.count)

            for associationDTO in associationDTOs {
                try checkCancelled()
                newAssociations.append(
                    try upsertContentVariantAssociation(from: associationDTO, content: content, in: ctx)
                )
            }

            try deleteMissing(content.variant_associations, keeping: Set(newAssociations.map(\.id)), in: ctx)

            if !sameIntIDs(content.variant_associations, newAssociations) {
                try checkCancelledBeforeRelationshipWrite()
                content.variant_associations = newAssociations
            }
        }

//        if let associationDTOs = dto.channel_associations {
//            var newAssociations: [ContentChannelAssociation] = []
//            newAssociations.reserveCapacity(associationDTOs.count)
//
//            for associationDTO in associationDTOs {
//                try checkCancelled()
//                newAssociations.append(
//                    try upsertContentChannelAssociation(from: associationDTO, content: content, in: ctx)
//                )
//            }
//
//            try deleteMissing(content.channel_associations, keeping: Set(newAssociations.map(\.id)), in: ctx)
//
//            if !sameIntIDs(content.channel_associations, newAssociations) {
//                try checkCancelledBeforeRelationshipWrite()
//                content.channel_associations = newAssociations
//            }
//        }

        if let associationDTOs = dto.venue_associations {
            var newAssociations: [ContentVenueAssociation] = []
            newAssociations.reserveCapacity(associationDTOs.count)

            for associationDTO in associationDTOs {
                try checkCancelled()
                newAssociations.append(
                    try upsertContentVenueAssociation(from: associationDTO, content: content, in: ctx)
                )
            }

            try deleteMissing(content.venue_associations, keeping: Set(newAssociations.map(\.id)), in: ctx)

            if !sameIntIDs(content.venue_associations, newAssociations) {
                try checkCancelledBeforeRelationshipWrite()
                content.venue_associations = newAssociations
            }
        }

        if let associationDTOs = dto.experience_associations {
            var newAssociations: [ContentExperienceAssociation] = []
            newAssociations.reserveCapacity(associationDTOs.count)

            for associationDTO in associationDTOs {
                try checkCancelled()
                newAssociations.append(
                    try upsertContentExperienceAssociation(from: associationDTO, content: content, in: ctx)
                )
            }

            try deleteMissing(content.experience_associations, keeping: Set(newAssociations.map(\.id)), in: ctx)

            if !sameIntIDs(content.experience_associations, newAssociations) {
                try checkCancelledBeforeRelationshipWrite()
                content.experience_associations = newAssociations
            }
        }

//        if let associationDTOs = dto.market_traits_associations {
//            var newAssociations: [ContentMarketTraitAssociation] = []
//            newAssociations.reserveCapacity(associationDTOs.count)
//
//            for associationDTO in associationDTOs {
//                try checkCancelled()
//                newAssociations.append(
//                    try upsertContentMarketTraitAssociation(from: associationDTO, content: content, in: ctx)
//                )
//            }
//
//            try deleteMissing(content.market_traits_associations, keeping: Set(newAssociations.map(\.id)), in: ctx)
//
//            if !sameIntIDs(content.market_traits_associations, newAssociations) {
//                try checkCancelledBeforeRelationshipWrite()
//                content.market_traits_associations = newAssociations
//            }
//        }

        return content
    }

    @discardableResult
    nonisolated static func upsertContentChildren(
        parentID: Int,
        from childDTOs: [ContentDTO],
        replaceExisting: Bool = false,
        in ctx: ModelContext
    ) throws -> [ContentItem] {

        try checkCancelled()

        let parent = try fetchOrInsert(ContentItem.self, id: parentID, in: ctx) {
            ContentItem(id: parentID)
        }

        var childrenByID: [Int: ContentItem] = [:]
        var orderedChildren: [ContentItem] = []

        if !replaceExisting {
            for existingChild in parent.content_children {
                childrenByID[existingChild.id] = existingChild
                orderedChildren.append(existingChild)
            }
        }

        for childDTO in childDTOs {
            try checkCancelled()

            let child = try upsertContent(
                from: childDTO,
                parent: parent,
                includeChildren: false,
                includePersonalityAssociations: true,
                in: ctx
            )

            if childrenByID[child.id] == nil {
                orderedChildren.append(child)
            }

            childrenByID[child.id] = child
        }

        let mergedChildren = orderedChildren.compactMap { childrenByID[$0.id] }

        if !sameIntIDs(parent.content_children, mergedChildren) {
            try checkCancelledBeforeRelationshipWrite()
            parent.content_children = mergedChildren
        }

        return mergedChildren
    }

    // MARK: - Personality

    @discardableResult
    nonisolated static func upsertPersonality(
        from dto: PersonalityDTO,
        in ctx: ModelContext
    ) throws -> Personality {

        try checkCancelled()

        let personality = try fetchOrInsert(Personality.self, id: dto.id, in: ctx) {
            Personality(id: dto.id)
        }

        personality.created_at = dto.created_at ?? personality.created_at
        personality.updated_at = dto.updated_at ?? personality.updated_at
        if personality.name != dto.name { personality.name = dto.name }
        if personality.desc != dto.description { personality.desc = dto.description }
        if personality.badge_title != dto.badge_title { personality.badge_title = dto.badge_title }
        if personality.badge_gradient_css != dto.badge_gradient_css { personality.badge_gradient_css = dto.badge_gradient_css }
        if personality.badge_text_color_hex != dto.badge_text_color_hex { personality.badge_text_color_hex = dto.badge_text_color_hex }
        if let mediaDTO = dto.primary_media {
            try checkCancelled()
            let media = try upsertMedia(from: mediaDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if personality.primary_media !== media {
                personality.primary_media = media
            }
        } else {
            try checkCancelledBeforeRelationshipWrite()
            if personality.primary_media != nil {
                personality.primary_media = nil
            }
        }

        return personality
    }


    @discardableResult
    nonisolated static func upsertPersonalityContentAssociations(
        personalityID: Int,
        from associationDTOs: [ContentPersonalityAssociationDTO],
        replaceExisting: Bool = false,
        in ctx: ModelContext
    ) throws -> [ContentPersonalityAssociation] {

        try checkCancelled()

        let personality = try fetchOrInsert(Personality.self, id: personalityID, in: ctx) {
            Personality(id: personalityID)
        }

        var associationsByID: [Int: ContentPersonalityAssociation] = [:]
        var orderedAssociations: [ContentPersonalityAssociation] = []

        if !replaceExisting {
            for existingAssociation in personality.content_associations {
                associationsByID[existingAssociation.id] = existingAssociation
                orderedAssociations.append(existingAssociation)
            }
        }

        for associationDTO in associationDTOs {
            try checkCancelled()
            guard let contentDTO = associationDTO.content else { continue }

            let content = try upsertContent(
                from: contentDTO,
                parent: nil,
                includeChildren: false,
                includePersonalityAssociations: false,
                in: ctx
            )

            let association = try upsertContentPersonalityAssociation(
                from: associationDTO,
                content: content,
                personality: personality,
                in: ctx
            )

            if associationsByID[association.id] == nil {
                orderedAssociations.append(association)
            }

            associationsByID[association.id] = association
        }

        let mergedAssociations = orderedAssociations.compactMap { associationsByID[$0.id] }

        if replaceExisting {
            try deleteMissing(personality.content_associations, keeping: Set(mergedAssociations.map(\.id)), in: ctx)
        }

        if !sameIntIDs(personality.content_associations, mergedAssociations) {
            try checkCancelledBeforeRelationshipWrite()
            personality.content_associations = mergedAssociations
        }

        return mergedAssociations
    }

    // MARK: - Association rows

    @discardableResult
    nonisolated static func upsertContentPersonalityAssociation(
        from dto: ContentPersonalityAssociationDTO,
        content: ContentItem,
        personality: Personality,
        in ctx: ModelContext
    ) throws -> ContentPersonalityAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(ContentPersonalityAssociation.self, id: dto.id, in: ctx) {
            ContentPersonalityAssociation(id: dto.id, content: content, personality: personality)
        }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.relationship != dto.relationship { association.relationship = dto.relationship }
        if association.order != dto.order { association.order = dto.order }
        association.content_id = content.id
        association.personality_id = personality.id

        try checkCancelledBeforeRelationshipWrite()
        if association.content?.id != content.id {
            association.content = content
        }
        if association.personality?.id != personality.id {
            association.personality = personality
        }

        return association
    }

    @discardableResult
    nonisolated static func upsertContentVariantAssociation(
        from dto: ContentVariantAssociationDTO,
        content: ContentItem,
        in ctx: ModelContext
    ) throws -> ContentVariantAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(ContentVariantAssociation.self, id: dto.id, in: ctx) {
            ContentVariantAssociation(id: dto.id, content: content)
        }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.order != dto.order { association.order = dto.order }
        association.content_id = content.id

        try checkCancelledBeforeRelationshipWrite()
        if association.content?.id != content.id {
            association.content = content
        }

        if association.product_id != dto.product_id { association.product_id = dto.product_id }
        if association.variant_id != dto.variant_id { association.variant_id = dto.variant_id }
        // Variant details now come from dto.products_cache, which is upserted before associations.
        // Keep this association as a lightweight link by id.
        let variant = try dto.variant_id.flatMap { try Storage.fetchById(Variant.self, id: $0, in: ctx) }

        try checkCancelledBeforeRelationshipWrite()
        if association.variant?.id != variant?.id {
            association.variant = variant
        }

        association.variant_year = nil
        association.variant_price = nil
        association.variant_num_dollar_signs = nil
        association.variant_fresh = nil
        association.variant_recommendable = nil
        association.variant_deleted_on_curation = nil
        association.variant_primary_image = nil
        association.variant_images = []

        return association
    }

    @discardableResult
    nonisolated static func upsertContentChannelAssociation(
        from dto: ContentChannelAssociationDTO,
        content: ContentItem,
        in ctx: ModelContext
    ) throws -> ContentChannelAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(ContentChannelAssociation.self, id: dto.id, in: ctx) {
            ContentChannelAssociation(id: dto.id, content: content)
        }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.order != dto.order { association.order = dto.order }
        association.content_id = content.id

        try checkCancelledBeforeRelationshipWrite()
        if association.content?.id != content.id {
            association.content = content
        }

        if let channelDTO = dto.channel {
            let channel = try upsertChannel(from: channelDTO, in: ctx)
            association.channel_id = channel.id

            try checkCancelledBeforeRelationshipWrite()
            if association.channel?.id != channel.id {
                association.channel = channel
            }
        } else {
            association.channel_id = nil

            try checkCancelledBeforeRelationshipWrite()
            association.channel = nil
        }

        return association
    }

    @discardableResult
    nonisolated static func upsertContentVenueAssociation(
        from dto: ContentVenueAssociationDTO,
        content: ContentItem,
        in ctx: ModelContext
    ) throws -> ContentVenueAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(ContentVenueAssociation.self, id: dto.id, in: ctx) {
            ContentVenueAssociation(id: dto.id, content: content)
        }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.order != dto.order { association.order = dto.order }
        association.content_id = content.id

        try checkCancelledBeforeRelationshipWrite()
        if association.content?.id != content.id {
            association.content = content
        }

        if association.venue_id != dto.venue_id { association.venue_id = dto.venue_id }
        // Venue details now come from dto.venues_cache, which is upserted before associations.
        let venue = try dto.venue_id.flatMap { try Storage.fetchById(Venue.self, id: $0, in: ctx) }

        try checkCancelledBeforeRelationshipWrite()
        if association.venue?.id != venue?.id {
            association.venue = venue
        }

        return association
    }

    @discardableResult
    nonisolated static func upsertContentExperienceAssociation(
        from dto: ContentExperienceAssociationDTO,
        content: ContentItem,
        in ctx: ModelContext
    ) throws -> ContentExperienceAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(ContentExperienceAssociation.self, id: dto.id, in: ctx) {
            ContentExperienceAssociation(id: dto.id, content: content)
        }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.order != dto.order { association.order = dto.order }
        association.content_id = content.id

        try checkCancelledBeforeRelationshipWrite()
        if association.content?.id != content.id {
            association.content = content
        }

        guard let experienceDTO = dto.experience else {
            association.experience_id = nil
            try checkCancelledBeforeRelationshipWrite()
            association.experience = nil
            return association
        }

        association.experience_id = experienceDTO.id

        let experience: Experience?
        if let venueID = experienceDTO.preferabli_venue_id,
           let venue = try Storage.fetchById(Venue.self, id: venueID, in: ctx) {
            experience = try upsertExperience(from: experienceDTO, venue: venue, in: ctx)
        } else if let existingExperience = try Storage.fetchById(Experience.self, id: experienceDTO.id, in: ctx) {
            experience = try upsertExperience(from: experienceDTO, venue: existingExperience.venue, in: ctx)
        } else {
            experience = nil
        }

        try checkCancelledBeforeRelationshipWrite()
        if association.experience?.id != experience?.id {
            association.experience = experience
        }

        return association
    }

    @discardableResult
    nonisolated static func upsertContentMarketTraitAssociation(
        from dto: ContentMarketTraitAssociationDTO,
        content: ContentItem,
        in ctx: ModelContext
    ) throws -> ContentMarketTraitAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(ContentMarketTraitAssociation.self, id: dto.id, in: ctx) {
            ContentMarketTraitAssociation(id: dto.id, content: content)
        }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.order != dto.order { association.order = dto.order }
        association.content_id = content.id

        try checkCancelledBeforeRelationshipWrite()
        if association.content?.id != content.id {
            association.content = content
        }

        if let traitDTO = dto.market_trait {
            let trait = try upsertMarketTraitReference(from: traitDTO, in: ctx)
            association.market_trait_id = trait.id

            try checkCancelledBeforeRelationshipWrite()
            if association.market_trait?.id != trait.id {
                association.market_trait = trait
            }
        } else {
            association.market_trait_id = nil

            try checkCancelledBeforeRelationshipWrite()
            association.market_trait = nil
        }

        return association
    }

    // MARK: - Reference helpers

    @discardableResult
    nonisolated static func upsertMarketTraitReference(
        from dto: MarketTraitDTO,
        in ctx: ModelContext
    ) throws -> MarketTrait {

        try checkCancelled()

        let trait = try fetchOrInsert(MarketTrait.self, id: dto.id, in: ctx) {
            MarketTrait(id: dto.id)
        }

        if trait.type != dto.type { trait.type = dto.type }
        if trait.name != dto.name { trait.name = dto.name }
        if trait.icon_url != dto.icon_url { trait.icon_url = dto.icon_url }
        trait.created_at = dto.created_at ?? trait.created_at
        trait.updated_at = dto.updated_at ?? trait.updated_at
        return trait
    }

    nonisolated private static func deleteMissing<T: HasIntID>(
        _ existing: [T],
        keeping keepIDs: Set<Int>,
        in ctx: ModelContext
    ) throws {
        for object in existing where !keepIDs.contains(object.id) {
            try checkCancelled()
            try checkCancelledBeforeRelationshipWrite()
            ctx.delete(object)
        }
    }
}

extension Storage {

    /// Finalize shared venue relationships once the entire itinerary response has
    /// been imported, before SwiftData reconciles inverse relationships at save.
    nonisolated static func finalizeItineraryRelationships(in ctx: ModelContext) throws {
        try finalizeItineraryTraitRelationships(in: ctx)
    }

    /// Rebuild both sides from the join rows' stable foreign keys, retaining saved
    /// and tombstoned rows as well as the current response's pending inserts.
    nonisolated private static func finalizeItineraryTraitRelationships(in ctx: ModelContext) throws {
        try checkCancelled()

        let pendingLinks = (ctx.insertedModelsArray + ctx.changedModelsArray)
            .compactMap { $0 as? VenueMarketTrait }
        let traitIDs = Array(Set(pendingLinks.map(\.trait_id)))
        guard !traitIDs.isEmpty else { return }

        let traitsByID = try fetchExistingMarketTraits(ids: traitIDs, in: ctx)
        let chunkSize = 500
        for start in stride(from: 0, to: traitIDs.count, by: chunkSize) {
            try checkCancelled()
            let chunk = Array(traitIDs[start..<min(start + chunkSize, traitIDs.count)])
            let links = try ctx.fetch(FetchDescriptor<VenueMarketTrait>(
                predicate: #Predicate { chunk.contains($0.trait_id) }
            ))
            let linksByTrait = Dictionary(grouping: links, by: \.trait_id)

            for traitID in chunk {
                try checkCancelledBeforeRelationshipWrite()
                guard let trait = traitsByID[traitID] else { continue }
                let traitLinks = linksByTrait[traitID] ?? []
                for link in traitLinks {
                    try checkCancelledBeforeRelationshipWrite()
                    link.trait = trait
                }
                trait.venue_market_traits = traitLinks
            }
        }
    }

    // MARK: - Itinerary collection

    /// Treats the market itinerary endpoint as the source of truth for public
    /// itineraries in that market. Private itineraries are unlocked separately.
    @discardableResult
    nonisolated static func upsertItineraries(
        from dtos: [ItineraryDTO],
        market: Market,
        replaceExisting: Bool = true,
        types: [String]? = nil,
        in ctx: ModelContext
    ) throws -> [Itinerary] {

        try checkCancelled()

        let requestedTypes = types.flatMap { $0.isEmpty ? nil : Set($0) }
        if replaceExisting {
            let keepIDs = Set(dtos.map(\.id))
            var scopeMarketIDs = Set<Int>()
            var pendingMarkets = [market]

            while let nextMarket = pendingMarkets.popLast() {
                guard scopeMarketIDs.insert(nextMarket.id).inserted else {
                    continue
                }

                pendingMarkets.append(contentsOf: nextMarket.submarkets)
            }

            for existing in try ctx.fetch(FetchDescriptor<Itinerary>())
            where existing.market_id.map(scopeMarketIDs.contains) == true
                && existing.`public`
                && (requestedTypes == nil || requestedTypes?.contains(existing.type ?? "") == true)
                && !keepIDs.contains(existing.id) {
                try checkCancelled()
                try checkCancelledBeforeRelationshipWrite()
                existing.isTombstoned = true
            }
        }

        var itineraries: [Itinerary] = []
        itineraries.reserveCapacity(dtos.count)

        for dto in dtos {
            try checkCancelled()

            let itineraryMarket: Market
            if let marketID = dto.market_id,
               let resolvedMarket = try Storage.fetchById(
                Market.self,
                id: marketID,
                in: ctx
               ) {
                itineraryMarket = resolvedMarket
            } else {
                itineraryMarket = market
            }

            itineraries.append(
                try upsertItinerary(
                    from: dto,
                    market: itineraryMarket,
                    in: ctx
                )
            )
        }

        return itineraries
    }

    // MARK: - Itinerary

    @discardableResult
    nonisolated static func upsertItinerary(
        from dto: ItineraryDTO,
        market: Market? = nil,
        ancestorItineraryIDs: Set<Int> = [],
        in ctx: ModelContext
    ) throws -> Itinerary {

        try checkCancelled()

        let itinerary = try fetchOrInsert(Itinerary.self, id: dto.id, in: ctx) {
            Itinerary(id: dto.id, market: market)
        }

        if itinerary.isTombstoned { itinerary.isTombstoned = false }

        // A linked itinerary may point back to one already being imported.
        guard !ancestorItineraryIDs.contains(dto.id) else { return itinerary }
        let itineraryAncestors = ancestorItineraryIDs.union([dto.id])

        if let createdAt = dto.created_at { itinerary.server_created_at = createdAt }
        itinerary.created_at = dto.created_at ?? itinerary.created_at
        itinerary.updated_at = dto.updated_at ?? itinerary.updated_at
        if itinerary.name != dto.name { itinerary.name = dto.name }
        if itinerary.type != dto.type { itinerary.type = dto.type }
        if itinerary.section_title_justification != dto.section_title_justification {
            itinerary.section_title_justification = dto.section_title_justification
        }
        if itinerary.section_title_size != dto.section_title_size {
            itinerary.section_title_size = dto.section_title_size
        }
        if itinerary.desc != dto.description { itinerary.desc = dto.description }
        if itinerary.curator_personality_description != dto.curator_personality_description {
            itinerary.curator_personality_description = dto.curator_personality_description
        }
        let marketID = market?.id ?? dto.market_id
        itinerary.market_id = marketID
        if itinerary.badge_title != dto.badge_title { itinerary.badge_title = dto.badge_title }
        if itinerary.badge_icon != dto.badge_icon { itinerary.badge_icon = dto.badge_icon }
        if itinerary.badge_gradient_css != dto.badge_gradient_css { itinerary.badge_gradient_css = dto.badge_gradient_css }
        if itinerary.badge_text_color_hex != dto.badge_text_color_hex { itinerary.badge_text_color_hex = dto.badge_text_color_hex }
        if itinerary.badge_color_hex_primary != dto.badge_color_hex_primary { itinerary.badge_color_hex_primary = dto.badge_color_hex_primary }
        if itinerary.badge_color_hex_secondary != dto.badge_color_hex_secondary { itinerary.badge_color_hex_secondary = dto.badge_color_hex_secondary }
        // Embedded itinerary references can omit their card color. Importing a
        // parent guide/itinerary must not erase a color loaded from full detail.
        // Root payloads remain authoritative, including clearing the color.
        if (ancestorItineraryIDs.isEmpty || dto.color_hex_primary != nil),
           itinerary.color_hex_primary != dto.color_hex_primary {
            itinerary.color_hex_primary = dto.color_hex_primary
        }
        if itinerary.text_color_hex != dto.text_color_hex { itinerary.text_color_hex = dto.text_color_hex }
        if itinerary.duration_minutes_low != dto.duration_minutes_low {
            itinerary.duration_minutes_low = dto.duration_minutes_low
        }
        if itinerary.duration_minutes_high != dto.duration_minutes_high {
            itinerary.duration_minutes_high = dto.duration_minutes_high
        }
        itinerary.distance_display_low = dto.distance_display_low
        itinerary.distance_display_high = dto.distance_display_high
        if itinerary.distance_display != dto.distance_display {
            itinerary.distance_display = dto.distance_display
        }
        if itinerary.distance_unit != dto.distance_unit {
            itinerary.distance_unit = dto.distance_unit
        }
        // Linked/list payloads may omit visibility. Preserve the known value;
        // only an explicit server value should change an existing unlocked badge.
        if let isPublic = dto.`public`, itinerary.`public` != isPublic {
            itinerary.`public` = isPublic
        }
        try checkCancelledBeforeRelationshipWrite()
        if itinerary.market?.id != market?.id {
            itinerary.market = market
        }
        
        if let personalityDTO = dto.curator_personality {
            try checkCancelled()
            let personality = try upsertPersonality(from: personalityDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if itinerary.curator_personality !== personality {
                itinerary.curator_personality = personality
            }
        } else if itinerary.curator_personality != nil {
            try checkCancelledBeforeRelationshipWrite()
            itinerary.curator_personality = nil
        }

        // The full itinerary payload is authoritative for primary_image; nil clears it.
        if let imageDTO = dto.primary_image {
            try checkCancelled()
            let image = try upsertMedia(from: imageDTO, in: ctx)

            try checkCancelledBeforeRelationshipWrite()
            if itinerary.primary_image !== image {
                itinerary.primary_image = image
            }
        } else if itinerary.primary_image != nil {
            try checkCancelledBeforeRelationshipWrite()
            itinerary.primary_image = nil
        }

        // Optional arrays only replace local data when the field is present. This keeps a
        // lightweight list response from erasing relationships hydrated by the detail call.
        if let imageDTOs = dto.images {
            var images: [Media] = []
            images.reserveCapacity(imageDTOs.count)

            for imageDTO in imageDTOs {
                try checkCancelled()
                images.append(try upsertMedia(from: imageDTO, in: ctx))
            }

            if !itinerarySameIntIDs(itinerary.images, images) {
                try checkCancelledBeforeRelationshipWrite()
                itinerary.images = images
            }
        }

        // Hydrate shared traits and their itinerary inverses before adding venue links.
        // Resolving cached traits afterward can reconcile a stale inverse snapshot and
        // nullify newly inserted VenueMarketTrait.trait relationships during save.
        if let traitDTOs = dto.market_trait_associations {
            var links: [ItineraryMarketTrait] = []
            links.reserveCapacity(traitDTOs.count)

            for traitDTO in traitDTOs {
                try checkCancelled()

                if let link = try upsertItineraryMarketTrait(
                    from: traitDTO,
                    itinerary: itinerary,
                    in: ctx
                ) {
                    links.append(link)
                }
            }

            let keepKeys = Set(links.map(\.key))
            for existing in itinerary.market_trait_associations where !keepKeys.contains(existing.key) {
                try checkCancelled()
                try checkCancelledBeforeRelationshipWrite()
                existing.isTombstoned = true
            }
            links += itinerary.market_trait_associations.filter { !keepKeys.contains($0.key) }

            if !itinerarySameKeys(itinerary.market_trait_associations, links) {
                try checkCancelledBeforeRelationshipWrite()
                itinerary.market_trait_associations = links
            }
        }

        if let itemDTOs = dto.itinerary_items {
            var items: [ItineraryItem] = []
            items.reserveCapacity(itemDTOs.count)

            for itemDTO in itemDTOs {
                try checkCancelled()
                items.append(
                    try upsertItineraryItem(
                        from: itemDTO,
                        itinerary: itinerary,
                        ancestorItineraryIDs: itineraryAncestors,
                        in: ctx
                    )
                )
            }

            try tombstoneMissingItineraryIntIDs(
                itinerary.itinerary_items,
                keeping: Set(items.map(\.id)),
                in: ctx
            )

            // Retain missing rows and their relationships for readers in other contexts.
            let activeIDs = Set(items.map(\.id))
            items += itinerary.itinerary_items.filter { !activeIDs.contains($0.id) }

            if !itinerarySameIntIDs(itinerary.itinerary_items, items) {
                try checkCancelledBeforeRelationshipWrite()
                itinerary.itinerary_items = items
            }
        }
        
        if let highlightDTOs = dto.highlights {
            var items: [ItineraryHighlight] = []
            items.reserveCapacity(highlightDTOs.count)

            for highlightDTO in highlightDTOs {
                try checkCancelled()
                items.append(
                    try upsertItineraryHighlight(
                        from: highlightDTO,
                        itinerary: itinerary,
                        in: ctx
                    )
                )
            }

            try tombstoneMissingItineraryIntIDs(
                itinerary.highlights,
                keeping: Set(items.map(\.id)),
                in: ctx
            )

            // Retain missing rows and their relationships for readers in other contexts.
            let activeIDs = Set(items.map(\.id))
            items += itinerary.highlights.filter { !activeIDs.contains($0.id) }

            if !itinerarySameIntIDs(itinerary.highlights, items) {
                try checkCancelledBeforeRelationshipWrite()
                itinerary.highlights = items
            }
        }

        return itinerary
    }
    
    @discardableResult
    nonisolated static func upsertItineraryHighlight(
        from dto: ItineraryHighlightDTO,
        itinerary: Itinerary? = nil,
        association: ItineraryItemAssociation? = nil,
        in ctx: ModelContext
    ) throws -> ItineraryHighlight {

        try checkCancelled()

        let item = try fetchOrInsert(ItineraryHighlight.self, id: dto.id, in: ctx) {
            ItineraryHighlight(id: dto.id, itinerary: itinerary, itinerary_item_association: association)
        }

        if item.isTombstoned { item.isTombstoned = false }

        try checkCancelledBeforeRelationshipWrite()
        if item.itinerary?.id != itinerary?.id { item.itinerary = itinerary }
        if item.itinerary_item_association?.id != association?.id {
            item.itinerary_item_association = association
        }
        if item.name != dto.name { item.name = dto.name }
        if item.desc != dto.description { item.desc = dto.description }
        if item.order != dto.order { item.order = dto.order }
        if item.icon_url != dto.icon_url { item.icon_url = dto.icon_url }
        if item.type != dto.type { item.type = dto.type }
        return item
    }

    // MARK: - ItineraryItem

    @discardableResult
    nonisolated static func upsertItineraryItem(
        from dto: ItineraryItemDTO,
        itinerary: Itinerary,
        ancestorItineraryIDs: Set<Int> = [],
        in ctx: ModelContext
    ) throws -> ItineraryItem {

        try checkCancelled()

        let item = try fetchOrInsert(ItineraryItem.self, id: dto.id, in: ctx) {
            ItineraryItem(id: dto.id, itinerary: itinerary)
        }

        if item.isTombstoned { item.isTombstoned = false }

        item.created_at = dto.created_at ?? item.created_at
        item.updated_at = dto.updated_at ?? item.updated_at
        if item.time != dto.time { item.time = dto.time }
        if item.name != dto.name { item.name = dto.name }
        if item.desc != dto.description { item.desc = dto.description }
        if item.order != dto.order { item.order = dto.order }
        let isOptional = dto.optional ?? false
        if item.optional != isOptional { item.optional = isOptional }
        let hideDetails = dto.hide_details ?? false
        if item.hide_details != hideDetails { item.hide_details = hideDetails }
        item.itinerary_id = itinerary.id
        if item.type != dto.type { item.type = dto.type }
        try checkCancelledBeforeRelationshipWrite()
        if item.itinerary?.id != itinerary.id {
            item.itinerary = itinerary
        }

        // Venues are handled first so embedded experiences can resolve their venue.
        if let associationDTOs = dto.item_associations {
            var associations: [ItineraryItemAssociation] = []
            associations.reserveCapacity(associationDTOs.count)

            for associationDTO in associationDTOs {
                try checkCancelled()
                associations.append(
                    try upsertItineraryItemAssociation(
                        from: associationDTO,
                        item: item,
                        parent: nil,
                        ancestorIDs: [],
                        ancestorItineraryIDs: ancestorItineraryIDs,
                        in: ctx
                    )
                )
            }

            try tombstoneMissingItineraryIntIDs(
                item.item_associations,
                keeping: Set(associations.map(\.id)),
                in: ctx
            )

            // Retain missing rows and their relationships for readers in other contexts.
            let activeIDs = Set(associations.map(\.id))
            associations += item.item_associations.filter { !activeIDs.contains($0.id) }

            if !itinerarySameIntIDs(item.item_associations, associations) {
                try checkCancelledBeforeRelationshipWrite()
                item.item_associations = associations
            }
        }

        return item
    }

    // MARK: - ItineraryMarketTrait

    @discardableResult
    nonisolated static func upsertItineraryMarketTrait(
        from dto: ItineraryMarketTraitDTO,
        itinerary: Itinerary,
        in ctx: ModelContext
    ) throws -> ItineraryMarketTrait? {

        try checkCancelled()

        guard let traitID = dto.market_trait?.id ?? dto.market_trait_id else {
            return nil
        }

        let trait: MarketTrait
        if let traitDTO = dto.market_trait {
            trait = try upsertMarketTraitReference(from: traitDTO, in: ctx)
        } else {
            trait = try fetchOrInsert(MarketTrait.self, id: traitID, in: ctx) {
                MarketTrait(id: traitID)
            }
        }

        let key = ItineraryMarketTrait.makeKey(
            itineraryID: itinerary.id,
            marketTraitID: trait.id
        )

        let link: ItineraryMarketTrait
        if let existing = try Storage.fetchByKey(
            ItineraryMarketTrait.self,
            key: key,
            in: ctx
        ) {
            link = existing
        } else {
            let created = ItineraryMarketTrait(
                key: key,
                itinerary: itinerary,
                market_trait: trait
            )
            ctx.insert(created)
            link = created
        }

        if link.isTombstoned { link.isTombstoned = false }

        link.key = key
        if link.remote_id != dto.id { link.remote_id = dto.id }
        link.created_at = dto.created_at ?? link.created_at
        link.updated_at = dto.updated_at ?? link.updated_at
        if link.order != dto.order { link.order = dto.order }
        link.itinerary_id = itinerary.id
        link.market_trait_id = trait.id

        try checkCancelledBeforeRelationshipWrite()
        if link.itinerary.id != itinerary.id {
            link.itinerary = itinerary
        }
        if link.market_trait.id != trait.id {
            link.market_trait = trait
        }

        return link
    }

    // MARK: - ItineraryItemVenueAssociation

    @discardableResult
    nonisolated static func upsertItineraryItemAssociation(
        from dto: ItineraryItemAssociationDTO,
        item: ItineraryItem,
        parent: ItineraryItemAssociation?,
        ancestorIDs: Set<Int>,
        ancestorItineraryIDs: Set<Int> = [],
        in ctx: ModelContext
    ) throws -> ItineraryItemAssociation {

        try checkCancelled()

        let association = try fetchOrInsert(
            ItineraryItemAssociation.self,
            id: dto.id,
            in: ctx
        ) {
            ItineraryItemAssociation(id: dto.id, itinerary_item: item)
        }

        if association.isTombstoned { association.isTombstoned = false }

        association.created_at = dto.created_at ?? association.created_at
        association.updated_at = dto.updated_at ?? association.updated_at
        if association.description != dto.description {
            association.description = dto.description
        }
        if association.local_tip_title != dto.local_tip_title {
            association.local_tip_title = dto.local_tip_title
        }
        if association.local_tip != dto.local_tip {
            association.local_tip = dto.local_tip
        }
        if association.button_title != dto.button_title {
            association.button_title = dto.button_title
        }
        if association.button_deeplink_url != dto.button_deeplink_url {
            association.button_deeplink_url = dto.button_deeplink_url
        }
        if association.button_icon != dto.button_icon {
            association.button_icon = dto.button_icon
        }
        if association.order != dto.order { association.order = dto.order }
        association.itinerary_item_id = parent == nil ? item.id : nil
        association.parent_association_id = parent?.id

        try checkCancelledBeforeRelationshipWrite()
        if association.itinerary_item?.id != (parent == nil ? item.id : nil) {
            association.itinerary_item = parent == nil ? item : nil
        }
        if association.parent_association?.id != parent?.id {
            association.parent_association = parent
        }

        let resolvedMedia: Media?
        if let mediaDTO = dto.primary_media {
            resolvedMedia = try upsertMedia(from: mediaDTO, in: ctx)
        } else {
            resolvedMedia = nil
        }

        let linkedItinerary: Itinerary?
        if let itineraryDTO = dto.itinerary {
            linkedItinerary = try upsertItinerary(
                from: itineraryDTO,
                ancestorItineraryIDs: ancestorItineraryIDs,
                in: ctx
            )
        } else {
            linkedItinerary = nil
        }
        try checkCancelledBeforeRelationshipWrite()
        association.itinerary_id = linkedItinerary?.id
        if association.itinerary?.id != linkedItinerary?.id {
            association.itinerary = linkedItinerary
        }

        let linkedCTAPage: CTAPage?
        if let pageDTO = dto.cta_page {
            linkedCTAPage = try upsertCTAPage(from: pageDTO, in: ctx)
        } else {
            linkedCTAPage = nil
        }
        try checkCancelledBeforeRelationshipWrite()
        association.cta_page_id = linkedCTAPage?.id
        if association.cta_page?.id != linkedCTAPage?.id {
            association.cta_page = linkedCTAPage
        }

        association.media_id = dto.primary_media?.id

        try checkCancelledBeforeRelationshipWrite()
        if association.media?.id != resolvedMedia?.id {
            association.media = resolvedMedia
        }

        let resolvedVenue: Venue?
        if let venueDTO = dto.venue {
            // Embedded destinations are references/previews. Reuse the complete
            // cached venue instead of rewriting its shared relationship graph
            // while Explore is displaying it. Only hydrate a missing destination.
            if let existingVenue = try Storage.fetchById(Venue.self, id: venueDTO.id, in: ctx) {
                resolvedVenue = existingVenue
            } else {
                resolvedVenue = try upsertVenue(from: venueDTO, in: ctx)
            }
        } else {
            resolvedVenue = nil
        }

        association.venue_id = dto.venue?.id

        try checkCancelledBeforeRelationshipWrite()
        if association.venue?.id != resolvedVenue?.id {
            association.venue = resolvedVenue
        }
        
        let experienceID = dto.experience?.id
        association.experience_id = experienceID

        let resolvedExperience: Experience?

        if let experienceDTO = dto.experience {
            let existingExperience = try Storage.fetchById(
                Experience.self,
                id: experienceDTO.id,
                in: ctx
            )

            if let existingExperience {
                // The experience endpoint owns cached experience details. A
                // lightweight itinerary reference must not rebuild that graph.
                resolvedExperience = existingExperience
            } else if let venue = try Storage.fetchById(
                Venue.self,
                id: experienceDTO.preferabli_venue_id,
                in: ctx
            ) {
                resolvedExperience = try upsertExperience(
                    from: experienceDTO,
                    venue: venue,
                    in: ctx
                )
            } else {
                // Keep the foreign key for a later detail load, without creating
                // an experience that lacks its required venue relationship.
                resolvedExperience = nil
            }
        } else {
            resolvedExperience = try Storage.fetchById(
                Experience.self,
                id: experienceID,
                in: ctx
            )
        }

        try checkCancelledBeforeRelationshipWrite()
        if association.experience?.id != resolvedExperience?.id {
            association.experience = resolvedExperience
        }

        if let highlightDTOs = dto.highlights {
            var highlights: [ItineraryHighlight] = []
            highlights.reserveCapacity(highlightDTOs.count)
            for highlightDTO in highlightDTOs {
                try checkCancelled()
                highlights.append(try upsertItineraryHighlight(
                    from: highlightDTO,
                    association: association,
                    in: ctx
                ))
            }
            try tombstoneMissingItineraryIntIDs(
                association.highlights,
                keeping: Set(highlights.map(\.id)),
                in: ctx
            )
            // Retain missing rows and their relationships for readers in other contexts.
            let activeIDs = Set(highlights.map(\.id))
            highlights += association.highlights.filter { !activeIDs.contains($0.id) }

            if !itinerarySameIntIDs(association.highlights, highlights) {
                try checkCancelledBeforeRelationshipWrite()
                association.highlights = highlights
            }
        }

        if let childDTOs = dto.item_association_children {
            var children: [ItineraryItemAssociation] = []
            children.reserveCapacity(childDTOs.count)
            let childAncestorIDs = ancestorIDs.union([dto.id])

            for childDTO in childDTOs where !childAncestorIDs.contains(childDTO.id) {
                try checkCancelled()
                children.append(
                    try upsertItineraryItemAssociation(
                        from: childDTO,
                        item: item,
                        parent: association,
                        ancestorIDs: childAncestorIDs,
                        ancestorItineraryIDs: ancestorItineraryIDs,
                        in: ctx
                    )
                )
            }

            try tombstoneMissingItineraryIntIDs(
                association.item_associations,
                keeping: Set(children.map(\.id)),
                in: ctx
            )

            // Retain missing rows and their relationships for readers in other contexts.
            let activeIDs = Set(children.map(\.id))
            children += association.item_associations.filter { !activeIDs.contains($0.id) }

            if !itinerarySameIntIDs(association.item_associations, children) {
                try checkCancelledBeforeRelationshipWrite()
                association.item_associations = children
            }
        }

        return association
    }

    // MARK: - Private comparison/deletion helpers

    @inline(__always)
    nonisolated private static func itinerarySameIntIDs<T: HasIntID>(
        _ lhs: [T],
        _ rhs: [T]
    ) -> Bool {
        guard lhs.count == rhs.count else { return false }

        for (left, right) in zip(lhs, rhs) where left.id != right.id {
            return false
        }

        return true
    }

    @inline(__always)
    nonisolated private static func itinerarySameKeys(
        _ lhs: [ItineraryMarketTrait],
        _ rhs: [ItineraryMarketTrait]
    ) -> Bool {
        guard lhs.count == rhs.count else { return false }

        for (left, right) in zip(lhs, rhs) where left.key != right.key {
            return false
        }

        return true
    }

    nonisolated private static func tombstoneMissingItineraryIntIDs<T: HasIntID & ItineraryTombstone>(
        _ existing: [T],
        keeping keepIDs: Set<Int>,
        in ctx: ModelContext
    ) throws {
        for object in existing where !keepIDs.contains(object.id) {
            try checkCancelled()
            try checkCancelledBeforeRelationshipWrite()
            if !object.isTombstoned { object.isTombstoned = true }
        }
    }
}
