package Live_Feed is

   type Step_Data is record
      Episode   : Natural := 0;
      Epsilon   : Float   := 0.0;
      Day       : Natural := 0;
      Tick      : Natural := 0;      
      Hunger    : Natural := 0;
      Food      : Natural := 0;    
      Row       : Natural := 0;     
      Col       : Natural := 0;
      Map_Food  : Boolean := False; 
      Exploring : Boolean := False; 
      Reward    : Integer := 0;
   end record;

   procedure Begin_Map;
   procedure Map_Row (Row : String);
   procedure End_Map;

   procedure Emit_Step
     (Data   : Step_Data;
      Action : String;
      Status : String);

   procedure Emit_Episode
     (Episode : Natural;
      Outcome : String;
      End_Day : Natural;
      Reward  : Integer);

   procedure Emit_Done (Episodes : Natural);

   function Img (Value : Integer) return String;
   function Img (Value : Float)   return String;   
   function Img (Value : Boolean) return String;   
   function Quote (Text : String) return String;   

end Live_Feed;
