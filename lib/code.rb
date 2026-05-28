module Code
  module_function

  def generate(length = 6)
    length.times.map { SecureRandom.random_number(10) }.join
  end

  def sanitize(input)
    input.to_s.gsub(/\D/, "")
  end
end
