import ReducerRegistry from '../../base/redux/ReducerRegistry';

export type CameraSource = 'front' | 'rear' | 'bfl' | 'unknown' | 'unavailable';

export interface IMeliOraCameraState {
    active: CameraSource;
    desired: CameraSource;
    error?: string;
    generation?: string;
    offered: CameraSource[];
    pending: boolean;
    preparing: boolean;
    requestId?: string;
}

export const MELIORA_CAMERA_SET = 'MELIORA_CAMERA_SET';
export const MELIORA_CAMERA_RESET = 'MELIORA_CAMERA_RESET';

const initialState: IMeliOraCameraState = {
    active: 'unknown',
    desired: 'unknown',
    offered: [],
    pending: false,
    preparing: false
};

ReducerRegistry.register<IMeliOraCameraState>('features/mobile/meliora-camera',
    (state = initialState, action): IMeliOraCameraState => {
        if (action.type === MELIORA_CAMERA_RESET) {
            return initialState;
        }
        if (action.type === MELIORA_CAMERA_SET) {
            return { ...state, ...action.value };
        }

        return state;
    });
