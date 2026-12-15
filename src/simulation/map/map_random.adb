package body Map_Random is

   use Interfaces;

   Mixer : constant Unsigned_32 := 16#9E37_79B9#;

   procedure Reset (Gen : out Generator; Seed : Natural) is
   begin
      Gen.State := Unsigned_32 (Seed) xor Mixer;
      if Gen.State = 0 then
         Gen.State := Mixer;
      end if;
   end Reset;

   function Next (Gen: in out Generator) return Unsigned_32
   is
      X : Unsigned_32 := Gen.State;
   begin
      X := X xor Shift_Left (X, 13);
      X := X xor Shift_Right (X, 17);
      X := X xor Shift_Left (X, 5);
      Gen.State := X;
      return X;
   end Next;


   function Between (Gen : in out Generator; Low, High : Integer) return Integer
   is
      Count : constant Unsigned_32 := Unsigned_32 (High - Low + 1);
   begin 
      return Low + Integer (Next (Gen) mod Count);
   end Between;
   
end Map_Random;