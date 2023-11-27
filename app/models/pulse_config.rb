class PulseConfig < ActiveRecord::Base
  PULSE_TYPE_SCHEDULED     = 'Scheduled'
  PULSE_TYPE_NON_SCHEDULED = 'Non-Scheduled'

  PULSE_TYPES = [PULSE_TYPE_SCHEDULED, PULSE_TYPE_NON_SCHEDULED]
  serialize :base_criteria_json, Hash

  [:name, :company_id].each do |_column|
    validates_presence_of _column, message: "^#{_column.to_s.split("_").map(&:camelcase).join(" ")} : Cannot be Empty."
  end

  validates :metabase_id, numericality: { only_integer: true, message: "^Metabase Id: is not a number"}
  has_many :scheduled_pulses, dependent: :destroy

  def toggle_pulse_config_state(state)
    self.update_attributes!(is_active: state)
  end
end

# == Schema Information
#
# Table name: pulse_configs
#
#  id                  :integer          not null, primary key
#  name                :string(255)
#  company_id          :integer
#  metabase_id         :integer
#  locked_parameters   :string(255)
#  unlocked_parameters :string(255)
#  pulse_type          :string(255)
#  base_criteria_json  :text
#  is_active           :boolean          default(TRUE)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
