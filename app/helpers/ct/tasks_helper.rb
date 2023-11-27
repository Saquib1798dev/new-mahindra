# == Schema Information
#
# Table name: ct_tasks
#
#  id                    :integer          not null, primary key
#  reference             :string(255)
#  task_type_id          :integer
#  customer_id           :integer
#  task_priority         :string(255)
#  start_no_earlier_than :datetime
#  transporter_id        :integer
#  trackable_id          :integer
#  trackable_type        :string(25)
#  valid_shifts          :string(255)
#  eta                   :datetime
#  group_id              :integer
#  operator_id           :integer
#  status                :string(15)
#  notes                 :text
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  tracking_rule_id      :integer
#  closed_at             :datetime
#  creator_id            :integer
#  updater_id            :integer
#  hold_type_id          :integer
#
# Indexes
#
#  idx_ct_tasks_task_type_id_status_start_time  (task_type_id,status,start_no_earlier_than)
#  idx_tasks1                                   (group_id,status,closed_at,start_no_earlier_than,operator_id)
#

module Ct::TasksHelper
  def task_close_link(task)
    unless task.status.eql?(Ct::Task::CLOSED) || task.task_type.auto_track_required
      link_to(request_close_ct_task_path(task.id), class: 'button', remote: true, method: :get) do
        content_tag(:span, 'close')
      end
    end
  end

  def task_relinquish_link(task)
    if task.status.in?([Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS]) &&
        (has_privilege?(:ct_head) || has_privilege?(:ct_supervisor) || has_privilege?(:ct_account_manager) )
      link_to(relinquish_ct_task_path(task.id),
              method: :put, confirm: "Unassign this task?") do
        image_tag("relinquish16.png",
                  alt: "Unassign", title: "Unassign", class: "tipsy_tag")
      end
    else
      ''
    end
  end

  def task_status_with_action(task)
    [task.status.humanize,
     if task.status.eql?(Ct::Task::ASSIGNED)
       ["to #{task.operator.try(:name)}", task_relinquish_link(task)].safe_join_for_html("")
     elsif task.status.eql?(Ct::Task::IN_PROGRESS)
       ["with #{task.operator.try(:name)}", task_relinquish_link(task)].safe_join_for_html("")
     elsif task.status.eql?(Ct::Task::CLOSED)
       "at #{formatted_date2(task.closed_at, true)}"
     end
    ].safe_join_for_html(' ')
  end

  def trackable_description(trackable)
    if trackable.is_a?(Lr)
      "LR# #{trackable.number}"
    elsif trackable.is_a?(Manifest)
      "Trip# #{trackable.number}"
    elsif trackable.is_a?(Company)
      "BA - #{trackable.name}"
    end
  end
end
