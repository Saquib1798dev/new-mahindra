class Documentation < ActiveRecord::Base
  IN  = 'In'
  OUT = 'Out'
  #before_save :sanitize_remarks
  validates_presence_of :state, :form_numbers
  validates_presence_of :movement_type, :message => '^In/Out should be selected'

  scope :state_and_direction, ->(input_state, mov_type) {
    where(movement_type: mov_type, state: input_state)
  }

  def self.find_documentation(input_state, mov_type=IN)
    records    = where(:movement_type => mov_type).where(:state => input_state)
    records.map { |r| r.id }
  end

  def self.find_for_outgoing(input_state)
    self.find_documentation(input_state, OUT)
  end

  def self.find_for_incoming(input_state)
    self.find_documentation(input_state, IN)
  end

  def self.form_list
    @form_list ||= all.map { |d| d.form_numbers }.uniq
  end

  def self.get_form_numbers_for(documentation_ids)
    if documentation_ids.present?
      records = where(:id => documentation_ids)
      records.map { |r| r.form_numbers }
    else
      []
    end
  end

  def self.documentation_remarks_for(record_ids)
    text_array = []
    if record_ids.present?
      records = where(:id => record_ids)
      records.each do |r|
        str = "* [" + r.form_numbers + "]"
        str << " - " + r.remarks if r.remarks.present?
        text_array.push(str)
      end
    end
    text_array
  end

  private

  # Doesnt' work well
  def sanitize_remarks
    self.remarks = CGI.escape(remarks) if remarks.present?
  end
end

# == Schema Information
#
# Table name: documentations
#
#  id            :integer          not null, primary key
#  state         :string(40)
#  movement_type :string(20)
#  form_numbers  :string(255)
#  remarks       :text
#  rule          :text
#  creator_id    :integer
#  updater_id    :integer
#  created_at    :datetime
#  updated_at    :datetime
#  country_code  :string(2)
#
# Indexes
#
#  index_documentations_on_state_and_movement_type  (state,movement_type)
#
