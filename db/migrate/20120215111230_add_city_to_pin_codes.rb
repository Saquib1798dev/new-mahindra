class AddCityToPinCodes < ActiveRecord::Migration
  def self.up
    add_column :pin_codes, :city, :string, :limit => 20
=begin
# will do this manually to reduce migration time
    PinCode.all.each do  |p|
      city = City.find_by_state_and_name(p.state, p.taluk) if p.state.present? && p.taluk.present?
      city = City.find_by_state_and_name(p.state, p.district) if city.blank? && p.state.present? && p.district.present?

      if city.present?
        p.city = city.name 
        p.save
      end

    end
=end
  end

  def self.down
    remove_column :pin_codes, :city
  end
end
