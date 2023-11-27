module PodsHelper
  def count_with_link_for_commerical(customer, count, criteria)
    count = count.to_i
    link_to_if !count.zero?, count, pod_lists_pods_path(data_criteria: criteria, customer: customer)
  end

  def count_with_link_for_branch(facility, count, criteria)
    count = count.to_i
    link_to_if !count.zero?, count, pod_lists_pods_path(data_criteria: criteria, facility: facility)
  end
end
