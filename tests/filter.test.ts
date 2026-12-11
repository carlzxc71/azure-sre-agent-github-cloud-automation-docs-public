import { stores } from "../src/stores/data";
import { filterStores } from "../src/stores/filter";

const ids = (query: string) => filterStores(query).map((store) => store.id);
const allIds = stores.map((store) => store.id);

describe("filterStores", () => {
  it.each([
    {
      name: "partial name matches several stores",
      query: "kaffe",
      check: (result: string[]) => {
        expect(result.length).toBeGreaterThanOrEqual(2);
        for (const store of filterStores("kaffe")) {
          expect(store.name.toLowerCase()).toContain("kaffe");
        }
      },
    },
    {
      name: "upper case gives the same stores as lower case",
      query: "KAFFE",
      check: (result: string[]) => expect(result).toEqual(ids("kaffe")),
    },
    {
      name: "non-ASCII name matches with the opposite case",
      query: "östra",
      check: (result: string[]) => expect(result).toEqual(["ostra-bokhandeln"]),
    },
    {
      name: "matches a name with surrounding spaces",
      query: "  kaffe  ",
      check: (result: string[]) => expect(result).toEqual(ids("kaffe")),
    },
    {
      name: "empty query returns every store in order",
      query: "",
      check: (result: string[]) => expect(result).toEqual(allIds),
    },
    {
      name: "whitespace-only query returns every store in order",
      query: " \t ",
      check: (result: string[]) => expect(result).toEqual(allIds),
    },
  ])("$name", ({ query, check }) => {
    check(ids(query));
  });
});
