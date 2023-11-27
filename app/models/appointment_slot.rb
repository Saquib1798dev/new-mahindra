class AppointmentSlot < ActiveRecord::Base
	belongs_to :company

	validates_format_of 			:slot_from, :slot_to, with: /\d\d:\d\d/, allow_blank: false
	validates_uniqueness_of   :name, :scope => [:company_id]
	validates_numericality_of :cut_off, allow_blank: true
	validate 									:validate_slots, :if => Proc.new { |r| r.changed? && (r.changes.keys - ["cut_off"]).present?}

	def is_active?(time=Time.now)
    time = Time.parse(time) if time.is_a?(String)
		time.beginning_of_day + ((from_hours - cut_off_hours).hours + (from_mins - cut_off_mins).minutes) > Time.now
	end

	def from_hours
		@from_hours ||= self.slot_from.split(":").first.to_i
	end

	def from_mins
		@from_mins ||= self.slot_from.split(":").last.to_i
	end

	def to_hours
		@to_hours ||= self.slot_to.split(":").first.to_i
	end

	def to_mins
		@to_mins ||= self.slot_to.split(":").last.to_i
	end

	def cut_off_hours
		@cut_off_hours ||= self.cut_off.to_s.split(".").first.to_i
	end

	def cut_off_mins
		@cut_off_mins ||= self.cut_off.to_s.split(".").last.to_i
	end

	def self.get_appointment_slots_for(companies, provided_service_option)
    slots = []
    companies.each do |company|
      next if company.blank?
      slots =  company.active_appointment_slots(provided_service_option)
      break if slots.present?
    end
   slots
   end

  def self.get_all_appointment_slots_only_for(company_ids)
    slots = self.where(company_id: company_ids)
    slots.map{|as| {id: as.id, company: as.company.try(:name), name: as.name.try(:titleize)}}
  end


	private

	def validate_slots
		if slot_from.size > 6 || slot_to.size > 6 || !slot_from.include?(":") || !slot_to.include?(":")
			errors.add(:base, "Enter only HH:MM format")
		elsif AppointmentSlot.where(company_id: company_id, slot_from: slot_from, slot_to: slot_to).present?
			errors.add(:base, "Record already exsits")
		else
			if Time.zone.parse("#{self.slot_from}") > Time.zone.parse("#{self.slot_to}")
				errors.add(:base, "Slot To should not be less than From")
			else
				from, from1, to, to1 = [self.slot_from.split(":"), self.slot_to.split(":")].flatten
				slot = (!(0..23).include?(from_hours) || !(0..59).include?(from_mins)) ? "From" :
				       (!(0..23).include?(to_hours) || !(0..59).include?(to_mins)) ? "To" : nil
				errors.add(:base, "#{slot} is not in valid Range of 00:00 to 23:59") if slot.present?
			end
		end			
	end

end

# == Schema Information
#
# Table name: appointment_slots
#
#  id         :integer          not null, primary key
#  company_id :integer
#  name       :string(255)
#  slot_from  :string(5)        default("09:00")
#  slot_to    :string(5)        default("18:00")
#  cut_off    :float
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime
#  updated_at :datetime
#
