with Interfaces;

package Map_Random is 

   type Generator is private;

   procedure Reset (Gen : out Generator; Seed : Natural);
   function Next (Gen : in out Generator) return Interfaces.Unsigned_32;
   function Between (Gen : in out Generator; Low, High : Integer) return Integer
      with Pre => Low <= High, 
           Post => Between'Result in Low .. High; 

   private 

   type Generator is record
      State : Interfaces.Unsigned_32 := 1;
   end record;

end Map_Random;