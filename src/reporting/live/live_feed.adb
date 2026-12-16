with Ada.Characters.Handling;
with Ada.Float_Text_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

package body Live_Feed is

   use Ada.Strings.Unbounded;

   Map_Buffer : Unbounded_String;
   Map_Rows   : Natural := 0;

   procedure Emit (Line : String) is
   begin
      Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Output, Line);
      Ada.Text_IO.Flush (Ada.Text_IO.Standard_Output);
   end Emit;

   ---------
   -- Img --
   ---------

   function Img (Value : Integer) return String is
   begin
      return Ada.Strings.Fixed.Trim (Integer'Image (Value), Ada.Strings.Both);
   end Img;

   function Img (Value : Float) return String is
      Buffer : String (1 .. 64);
      Last   : Natural;
   begin
      if Value /= Value                       --  NaN
        or else Value > Float'Last
        or else Value < Float'First
      then
         return "0";                          --  NaN/Inf
      end if;

      Ada.Float_Text_IO.Put (Buffer, Value, Aft => 4, Exp => 0);

      declare
         Text : constant String :=
           Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
      begin
         Last := Text'Last;
         while Last > Text'First and then Text (Last) = '0' loop
            Last := Last - 1;
         end loop;
         if Text (Last) = '.' then
            Last := Last - 1;
         end if;

         if Text (Text'First .. Last) = "-0" then
            return "0";
         end if;
         return Text (Text'First .. Last);
      end;
   end Img;

   function Img (Value : Boolean) return String is
   begin
      return (if Value then "true" else "false");
   end Img;

   -----------
   -- Quote --
   -----------

   function Quote (Text : String) return String is
      Result : Unbounded_String := To_Unbounded_String ("""");
   begin
      for C of Text loop
         case C is
            when '"'  => Append (Result, "\""");
            when '\'  => Append (Result, "\\");
            when others =>
               if Character'Pos (C) < 32 then
                  Append (Result, ' ');
               else
                  Append (Result, C);
               end if;
         end case;
      end loop;
      Append (Result, '"');
      return To_String (Result);
   end Quote;

   function Upper (Text : String) return String is
     (Quote (Ada.Characters.Handling.To_Upper
               (Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both))));

   --  Pares "chave":valor
   function Field (Key, Value : String) return String is
     ("""" & Key & """:" & Value);

   ---------
   -- Map --
   ---------

   procedure Begin_Map is
   begin
      Map_Buffer := Null_Unbounded_String;
      Map_Rows   := 0;
   end Begin_Map;

   procedure Map_Row (Row : String) is
   begin
      if Map_Rows > 0 then
         Append (Map_Buffer, ',');
      end if;
      Append (Map_Buffer, Quote (Row));
      Map_Rows := Map_Rows + 1;
   end Map_Row;

   procedure End_Map is
   begin
      Emit ("{" & Field ("type", """map""") & ","
            & Field ("rows", "[" & To_String (Map_Buffer) & "]") & "}");
   end End_Map;

   ---------------
   -- Emit_Step --
   ---------------

      --  [true,false,true]
   function Flags (Values : Flag_List) return String is
      Result : Unbounded_String := To_Unbounded_String ("[");
   begin
      for Index in Values'Range loop
         if Index > Values'First then
            Append (Result, ',');
         end if;
         Append (Result, Img (Values (Index)));
      end loop;
      Append (Result, ']');
      return To_String (Result);
   end Flags;

   procedure Emit_Step
     (Data   : Step_Data;
      Action : String;
      Status : String;
      Bushes : Flag_List) is
   begin
      Emit ("{" & Field ("type", """step""")
            & "," & Field ("episode",   Img (Data.Episode))
            & "," & Field ("epsilon",   Img (Data.Epsilon))
            & "," & Field ("day",       Img (Data.Day))
            & "," & Field ("tick",      Img (Data.Tick))
            & "," & Field ("hunger",    Img (Data.Hunger))
            & "," & Field ("food",      Img (Data.Food))
            & "," & Field ("row",       Img (Data.Row))
            & "," & Field ("col",       Img (Data.Col))
            & "," & Field ("bushes",    Flags (Bushes))
            & "," & Field ("action",    Upper (Action))
            & "," & Field ("exploring", Img (Data.Exploring))
            & "," & Field ("reward",    Img (Data.Reward))
            & "," & Field ("status",    Upper (Status))
            & "}");
   end Emit_Step;

   ------------------
   -- Emit_Episode --
   ------------------

   procedure Emit_Episode
     (Episode : Natural;
      Outcome : String;
      End_Day : Natural;
      Reward  : Integer) is
   begin
      Emit ("{" & Field ("type", """episode""")
            & "," & Field ("episode", Img (Episode))
            & "," & Field ("outcome", Upper (Outcome))
            & "," & Field ("end_day", Img (End_Day))
            & "," & Field ("reward",  Img (Reward))
            & "}");
   end Emit_Episode;

   ---------------
   -- Emit_Done --
   ---------------

   procedure Emit_Done (Episodes : Natural) is
   begin
      Emit ("{" & Field ("type", """done""") & ","
            & Field ("episodes", Img (Episodes)) & "}");
   end Emit_Done;

end Live_Feed;
