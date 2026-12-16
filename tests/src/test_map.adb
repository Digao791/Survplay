with Game_Config;

package body Test_Map is

   procedure Load is
      Layout : Game_Config.Layout_Rows := (others => (others => '.'));
      Last_Row    : constant Positive := Game_Config.Grid_Rows;
      Last_Column : constant Positive := Game_Config.Grid_Columns;
   begin
      Layout (Rock.Row) (Rock.Column) := '#';
      Layout (Bush.Row) (Bush.Column) := 'F';       -- bush 1
      Layout (Last_Row) (1)           := 'F';       -- bush 2
      Layout (Last_Row) (Last_Column) := 'F';       -- bush 3
      Grid.Load (Layout);
   end Load;

end Test_Map;