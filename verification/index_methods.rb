# Parse only. Never evaluate MOD source.
require "ripper"
require "json"
class IndexParser < Ripper::SexpBuilderPP
  attr_reader :errors
  def on_parse_error(message)
    (@errors ||= []) << [lineno,message]
  end
end
def token(node)
  return "" unless node.is_a?(Array)
  return node[1] if node[0].to_s.start_with?("@")
  return token(node[1])+"::"+token(node[2]) if node[0]==:const_path_ref
  token(node[1])
end
def walk(x,owner,method,output)
  return unless x.is_a?(Array)
  kind=x[0]
  case kind
  when :module,:class
    name=token(x[1])
    owner=owner.empty? || name.include?("::") ? name : owner+"::"+name
    method=""
  when :sclass
    owner+=".singleton"
  when :def,:defs
    id=x[kind==:def ? 1 : 3]
    method=id[1]
    output << [id[2][0],owner,kind,method,""]
  when :alias
    id=x[1].flatten
    output << [id.grep(Integer).first,owner,kind,token(x[1]),token(x[2])]
  when :vcall,:fcall,:command,:call,:command_call
    id=x[[:call,:command_call].include?(kind) ? 3 : 1]
    output << [id[2][0],owner,:call,method,id[1]] if id.is_a?(Array) && id[2]
  end
  x.each { |part| walk(part,owner,method,output) if part.is_a?(Array) }
end
def index_source(hex)
  source=[hex].pack("H*").force_encoding("UTF-8")
  parser=IndexParser.new(source)
  rows=[]
  walk(parser.parse,"","",rows)
  [parser.errors, rows]
end
