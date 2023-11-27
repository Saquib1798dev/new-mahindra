class Ct::SeatAssignment < ActiveRecord::Base
  belongs_to :group, class_name: 'Ct::Group'
  belongs_to :shift, class_name: 'Ct::Shift'
  belongs_to :seat, class_name: 'Ct::Seat'

  validates_presence_of :group_id, :shift_id, :seat_id
  validates_uniqueness_of :seat_id, scope: :shift_id, message: "is already assignment to a group"

  def self.set_seat_assignments(shift, group, new_seats)
    existing_seats = Ct::SeatAssignment.where(shift_id: shift.id, group_id: group.id).map(&:seat).compact.map(&:number) || []
    Ct::SeatAssignment.where(shift_id: shift.id, group_id: group.id, seat_id: Ct::Seat.where(company_id: shift.company_id, number: existing_seats - new_seats).map(&:id)).destroy_all
    (new_seats - existing_seats).each { |s| Ct::SeatAssignment.create(shift_id: shift.id, group_id: group.id, seat_id: Ct::Seat.find_by_company_id_and_number(shift.company_id, s).id) }
  end

end

# == Schema Information
#
# Table name: ct_seat_assignments
#
#  id         :integer          not null, primary key
#  group_id   :integer
#  shift_id   :integer
#  seat_id    :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_ct_seat_assignments_on_shift_id_and_group_id  (shift_id,group_id)
#  index_ct_seat_assignments_on_shift_id_and_seat_id   (shift_id,seat_id)
#
