import { render } from '@testing-library/react';
import type { ReactElement } from 'react';
import { MemoryRouter, Route, Routes } from 'react-router';
import '../i18n';
import { Root } from '../Root';

export function renderAt(path: string, routes: ReactElement) {
  return render(
    <Root>
      <MemoryRouter initialEntries={[path]}>
        <Routes>{routes}</Routes>
      </MemoryRouter>
    </Root>,
  );
}

export { Route };
