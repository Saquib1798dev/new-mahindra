class AddFuelPriceLocations < ActiveRecord::Migration
  def up
  	['Delhi', 'Mumbai', 'Kolkata', 'Bangalore', 'Chennai'].each do |city|
  		CategoryCode.create(name: city, category: "FuelLocation") unless CategoryCode.where(name: city, category: "FuelLocation").present?
  	end
  end

  def down
  end
end
