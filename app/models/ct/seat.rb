class Ct::Seat < ActiveRecord::Base
  belongs_to :company
  has_many :seat_assignments, class_name: 'Ct::SeatAssignment', dependent: :destroy
  has_many :operator_assignments, class_name: 'Ct::OperatorAssignment', dependent: :destroy

  validates_presence_of :company_id, :number

  def self.set_seat_numbers(company, csv)
    new_seats = csv.split(',').map(&:strip).sort.uniq
    existing_seats = Ct::Seat.where(company_id: company.id).map(&:number)
    Ct::Seat.where(company_id: company.id, number: existing_seats - new_seats).destroy_all
    (new_seats - existing_seats).each { |num| Ct::Seat.create(company_id: company.id, number: num) }
  end
end

# == Schema Information
#
# Table name: ct_seats
#
#  id         :integer          not null, primary key
#  company_id :integer
#  number     :string(10)
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_ct_seats_on_company_id  (company_id)
#
