with Grid;

package Survival is
   type Run_Status is (Running, Dead, Goal_Reached);
   type Game_State is private;
   type Action is (Wait, Eat, Move_North, Move_South, Move_West, Move_East);

   Hunger_Per_Day : constant Natural := 10;
   Hunger_Relief  : constant Natural := 30;
   Fatal_Hunger   : constant Natural := 100;
   Survival_Goal  : constant Positive := 100;
   Initial_Food   : constant Positive := 29;
   Food_Capacity  : constant Positive := 33;
   Rations_Per_Pickup   : constant Positive := 4;
   Ticks_Per_Day  : constant Positive := 24;

   subtype Day_Tick is Natural range 0 .. Ticks_Per_Day - 1;

   procedure Step(State : in out Game_State; Choice : Action);
   function Day (State : Game_State) return Positive;
   function Hunger (State : Game_State) return Natural;
   function Status (State : Game_State) return Run_Status;
   function Food (State : Game_State) return Natural;
   function Player_Position (State : Game_State) return Grid.Position;
   function Tile_At(State : Game_State; Position : Grid.Position) return Grid.Tile;
   function Has_Map_Food(State : Game_State) return Boolean;
   function Tick (State: Game_State) return Day_Tick;

   private
      type Game_State is record
         Current_Day  : Positive := 1;
         Hunger_Level : Natural := 0;
         Current_Status : Run_Status := Running;
         Food_Stock : Natural := Initial_Food;
         Location    : Grid.Position := Grid.Start_Position;
         Food_Available : Boolean := True;
         Current_Tick   : Day_Tick := Day_Tick'First;
      end record;
end Survival;