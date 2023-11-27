class ChangeLtrsLitres < ActiveRecord::Migration
  def change
  	CategoryCode.where(name: "Ltrs", category: "UnitType").update_all(name: "Litres")
  end
end
