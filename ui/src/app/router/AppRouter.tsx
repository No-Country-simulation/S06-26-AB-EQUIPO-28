// ---------------------------------------------------------------------------
// AppRouter — React Router v6+ application router.
//
// Defines the top-level route table.  All routes are wrapped in AppLayout
// which provides the persistent navbar shell.  Unknown paths and the root
// ("/") redirect to the panel — the primary interface.
//
// Route structure:
//   /           → LandingPage
//   /mapa      → PanelDemoPage (unified map + table view)
//   /metodologia → MethodologyPage
//   *           → redirect → /mapa
// ---------------------------------------------------------------------------

import { lazy, Suspense } from "react";
import {
  BrowserRouter,
  Routes,
  Route,
  Navigate,
} from "react-router-dom";
import { AppLayout } from "@/app/layout";
import { Spinner } from "@/shared/ui/Spinner";

const LandingPage = lazy(() =>
  import("@/pages/landing").then(({ LandingPage }) => ({ default: LandingPage })),
);
const MethodologyPage = lazy(() =>
  import("@/pages/methodology").then(({ MethodologyPage }) => ({ default: MethodologyPage })),
);
const PanelDemoPage = lazy(() =>
  import("@/pages/panel").then(({ PanelDemoPage }) => ({ default: PanelDemoPage })),
);

export function AppRouter() {
  return (
    <BrowserRouter>
      <AppLayout>
        <Suspense fallback={<div className="flex min-h-[40vh] items-center justify-center" role="status"><Spinner /></div>}>
          <Routes>
            <Route path="/" element={<LandingPage />} />
            <Route path="/metodologia" element={<MethodologyPage />} />
            <Route path="/mapa" element={<PanelDemoPage />} />
            <Route path="*" element={<Navigate to="/mapa" replace />} />
          </Routes>
        </Suspense>
      </AppLayout>
    </BrowserRouter>
  );
}
