module Paginatable
  extend ActiveSupport::Concern

  private

  # Returns one page of the scope and sets what shared/_pagination needs.
  # Pass total: when the scope is grouped and can't simply be counted.
  def paginate(scope, per_page: 25, total: scope.count)
    @total_count = total
    @total_pages = [ (total / per_page.to_f).ceil, 1 ].max
    @page = params[:page].to_i.clamp(1, @total_pages)
    scope.limit(per_page).offset((@page - 1) * per_page)
  end
end
