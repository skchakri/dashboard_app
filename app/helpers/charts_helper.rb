module ChartsHelper
  # Round axis maximum (1, 2 or 5 times a power of ten) at or above the value.
  def axis_max(value)
    return 1 if value <= 1

    magnitude = 10**Math.log10(value).floor
    [ 1, 2, 5, 10 ].map { |step| step * magnitude }.find { |candidate| candidate >= value }
  end
end
