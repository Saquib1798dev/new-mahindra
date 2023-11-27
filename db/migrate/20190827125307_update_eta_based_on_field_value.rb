class UpdateEtaBasedOnFieldValue < ActiveRecord::Migration
  def up
  	companies = Company.where("eta_based_on = ? OR  eta_based_on = ?", "Actual Pickup date", "Dispatch date")
  	companies.each do |cp|
  		if cp.eta_based_on == "Actual Pickup date"
  			cp.eta_based_on = "Actual Pickup Date"
  		elsif cp.eta_based_on == "Dispatch date"
  			cp.eta_based_on = "Dispatch Date"
  		end
  		cp.save if cp.changed?
  	end
  end
end
