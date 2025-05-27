class RecordFuelPriceWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(fuel_price_id)
    fuel_price = FuelPrice.find_by(id: fuel_price_id)
    return unless fuel_price

    fuel_price.record_fuel_price
  end
end
