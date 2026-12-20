import { describeRule } from "../support/rule-fixtures.js";

describeRule("test-order", {
  messages: [
    "describe 'parseRow' comes after 'countRows', but invalid-order.ts defines parseRow first. Move it above 'countRows'.",
    "describe 'formatRow' comes after 'countRows', but invalid-order.ts defines formatRow first. Move it above 'countRows'.",
    "describe 'Header' comes after 'Footer', but invalid-component.tsx defines Header first. Move it above 'Footer'.",
    "describe 'useRows' comes after 'useTotal', but invalid-hook.ts defines useRows first. Move it above 'useTotal'.",
  ],
});
