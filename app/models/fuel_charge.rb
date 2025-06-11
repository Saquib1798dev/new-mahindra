class FuelCharge < ActiveRecord::Base

  AUTOGAS    = "AutoGas"
  CNG        = "CNG"
  DIESEL     = "Diesel"
  FUEL_TYPES = [DIESEL, CNG, AUTOGAS]
  
  validates_presence_of         :recorded_date, :fuel_location_id, :base_fuel_price
  belongs_to					:fuel_location, :class_name => 'CategoryCode'
  belongs_to          :service_provider
  after_save					:check_contracts_against_rate_change

  acts_as_xapian      :texts => [:fuel_location_name]

  def fuel_location_name
    fuel_location_type == FuelLocation::FUEL_LOCATION_MULTIPLE ?  FuelLocation.find_by_id(fuel_location_id).try(:name) + " (M)" 
                          : CategoryCode.find_by_id(fuel_location_id).try(:name)
  end

  def get_fuel_location_names
    fuel_location_type == FuelLocation::FUEL_LOCATION_MULTIPLE ?  FuelLocation.find_by_id(fuel_location_id)&.fuel_location_details&.map { |fld| fld.location_name}&.uniq&.map(&:inspect)&.join(', ')&.delete('"') : nil
  end

  def check_contracts_against_rate_change
  	if SidekiqWorker.is_worker_active?(CheckContractsForRateWorker)
      Rails.logger.info("Sidekiq active - queuing CheckContractsForRateWorker")
      CheckContractsForRateWorker.perform_async
    else
      Rails.logger.info("Sidekiq inactive - using Delayed Job for check_contracts_for_rate")
      FuelCharge.send_later(:check_contracts_for_rate)
    end    
  end

  def revision_task_type
    @revision_task_type ||= RevisionTaskType.find_by_revision_type_id(4)
  end

  def check_contracts_for_rate
    contracts_set_by_fuel = Contract.where(set_by_fuel: true, fuel_type: fuel_type).
                                     where(fuel_location_id: fuel_location_id, fuel_location_type: fuel_location_type).
                                     where('next_revision_date is null or next_revision_date <= ?', Date.tomorrow.end_of_day).
                                     valid_for_date(recorded_date).all
    contracts_set_by_fuel.each do |contract|
      averaging = contract.average_revision_cycle_period.present?
      next if !averaging && contract.automatic_charge_revision_required?
      next if averaging && (contract.next_revision_date.blank? || contract.next_revision_date > Date.tomorrow)
      if SidekiqWorker.is_worker_active?(RecordEventOrReviseContractWorker)
        Rails.logger.info("Sidekiq active - queuing RecordEventOrReviseContractWorker")
        RecordEventOrReviseContractWorker.perform_async(contract.id)
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for record_event_or_revise_contract")
        FuelCharge.send_later(:record_event_or_revise_contract, contract)
      end      
    end
  end

  def record_event_or_revise_contract(contract, for_date=nil)
    return if contract.blank?

    Contract.transaction do
      averaging = contract.average_revision_cycle_period.present?
      return if !averaging && contract.automatic_charge_revision_required?
      return if averaging && for_date.blank? && (contract.next_revision_date.blank? || contract.next_revision_date > Date.tomorrow)
      return if for_date.present? && (!contract.automatic_charge_revision_required? || !for_date.respond_to?(:to_date))

      for_date = for_date.presence&.to_date
      for_date = contract.next_revision_date_for(for_date - 1.days) if for_date.present?

      return if for_date.present? && (for_date > Date.tomorrow || for_date >= contract.next_revision_date)

      current_price = averaging ? get_averaging_period_fuel_price(contract, for_date) : base_fuel_price.to_f
      if current_price.present?
        if contract.automatic_charge_revision_required?
          contract.revise_charge_for_fuel(current_price, for_date)
        elsif contract.requires_fuel_revision?(current_price)
          record_fuel_event(contract)
        end
      end
      
      if averaging && for_date.blank? && contract.next_revision_date <= Date.tomorrow && 
          (current_price.present? || contract.next_revision_date_for(contract.next_revision_date) <= Date.tomorrow)
        contract.reset_next_revision_date(contract.next_revision_date) 
        if SidekiqWorker.is_worker_active?(RecordEventOrReviseContractWorker)
          Rails.logger.info("Sidekiq active - queuing RecordEventOrReviseContractWorker")
          RecordEventOrReviseContractWorker.perform_async(contract.id)
        else
          Rails.logger.info("Sidekiq inactive - using Delayed Job for record_event_or_revise_contract")
          FuelCharge.send_later(:record_event_or_revise_contract, contract)
        end        
      end
    end
  end


  def record_fuel_event(contract)
    return unless contract.present?
    return if RevisionRequestHeader.where(entityable_type: "Contract", entityable_id: contract.id, active: true).joins(:ct_tasks).where("ct_tasks.status not in (?)", [Ct::Task::CLOSED]).present?

    attrs = {requester_notes: "Fuel price change is impacting contract #{contract.try(:name)}"}
    attrs[:revision_details] = {field_name: "base_fuel_price", current_value: contract.base_fuel_price.to_f, requested_value: self.base_fuel_price.to_f, 
                                current_unit_measure: "Per Liter", requested_unit_measure: "Per Liter",
                                notes: "Fuel price at #{fuel_location.try(:name)} on #{TranstechHelper.notify_date_without_time(recorded_date)} is #{self.base_fuel_price.to_f}"}
    RevisionRequestHeader.create_contract_revision_detail(attrs, contract, revision_task_type)
    contract.create_general_event({description: "Revision Task is Generated.(Manual Revision)"})
  end 

  def get_averaging_period_fuel_price(contract, for_date=nil)
    return unless contract.present? && contract.fuel_location_id.present? && contract.average_revision_cycle_period.present?

    revision_date = for_date.presence || contract.next_revision_date.presence || Date.today
    base_date = revision_date - 1.day
    start_date, end_date = case contract.average_revision_cycle_period
                           when "DAILY"
                             [base_date.beginning_of_day, base_date.end_of_day]
                           when "WEEKLY"
                             [base_date.beginning_of_week(:monday).beginning_of_day, base_date.end_of_week(:monday).end_of_day]
                           when "MONTHLY"
                             [base_date.beginning_of_month.beginning_of_day, base_date.end_of_month.end_of_day]
                           when "QUARTERLY"
                             [base_date.beginning_of_quarter.beginning_of_day, base_date.end_of_quarter.end_of_day]
                           when "FORTNIGHTLY"
                              mid_date = base_date.beginning_of_month + 14.days
                              if base_date > mid_date
                                [ base_date.beginning_of_month.beginning_of_day, mid_date.end_of_day ]                            
                              else
                                [(base_date.beginning_of_month - 14.days).beginning_of_day, (base_date.beginning_of_month - 1).end_of_day ]                            
                              end
                           else
                             [base_date.next.beginning_of_day, base_date.beginning_of_day] #so no record comes
                           end

    fuel_charges = FuelCharge.where(fuel_location_id: contract.fuel_location_id, fuel_type: contract.fuel_type).
                              where('recorded_date BETWEEN ? AND ?', start_date, end_date).all
    return nil if fuel_charges.size < 1
    fuel_charges.sum(&:base_fuel_price) / fuel_charges.size
  end



end

# == Schema Information
#
# Table name: fuel_charges
#
#  id                  :integer          not null, primary key
#  recorded_date       :datetime
#  fuel_location_id    :integer
#  base_fuel_price     :decimal(12, 3)
#  processed           :boolean          default(FALSE)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  service_provider_id :integer
#  location_ref1       :string(255)
#  location_ref2       :string(255)
#  location_ref3       :string(255)
#  fuel_type           :string(50)
#  fuel_location_type  :string(255)
#
