class FuelChargeChangeMessageTypeAddition < ActiveRecord::Migration
  def up
  	[["FUEL_CHARGE_CHANGE", "ShipxMessageTypeList"],
     ["FUEL_CHARGE_CHANGE", "UserAllowedShipxMessageTypeList"]].each { |name, category|
      if CategoryCode.where(name: name, category: category).count.zero?
        CategoryCode.create(name: name, category: category)
        puts "Inserted CategoryCode: #{name} / #{category}"
      end
    }
  end

  def down
  end
end
